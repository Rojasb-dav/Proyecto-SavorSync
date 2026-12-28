package co.edu.umb.foodies.backend.service;

import java.util.*;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;
import lombok.RequiredArgsConstructor;

/** Only generic, non-security alerts. The adapter must resolve the destination privately.
 * A claimed row stays uncertain if the process dies before acknowledging the result. */
@Service
@RequiredArgsConstructor
public class NoticeOutbox {
    public record Envelope(long id,String key,String channel,String account,boolean staff,String device,
                           String resource,String resourceId,int attempt) {}
    public interface Transport {
        boolean supports(String channel);
        DeliveryEvents.Result send(Envelope message);
    }
    private final JdbcTemplate db;
    private final TransactionTemplate tx;
    private final List<Transport> adapters;

    @Scheduled(fixedDelay=15000)
    public void drain(){
        if(adapters.isEmpty())return;
        for(int i=0;i<20;i++){
            Envelope item=tx.execute(t->claim());
            if(item==null)return;
            var transport=adapters.stream().filter(a->a.supports(item.channel())).findFirst();
            if(transport.isEmpty()) {
                db.update("UPDATE entregas_aviso SET estado='pendiente',intentos=intentos-1,siguiente=NOW()+INTERVAL 5 MINUTE WHERE id=?",item.id());
                continue;
            }
            DeliveryEvents.Result result;
            try {result=transport.get().send(item);}
            catch(RuntimeException ambiguous){continue;}
            tx.executeWithoutResult(t->finish(item,result));
        }
    }

    private Envelope claim(){
        var ids=db.queryForList("""
            SELECT id FROM entregas_aviso WHERE estado='pendiente' AND siguiente<=NOW(6)
            ORDER BY siguiente,id LIMIT 1 FOR UPDATE SKIP LOCKED
            """,Long.class);
        if(ids.isEmpty())return null;
        long id=ids.get(0);
        List<Envelope> rows=db.query("""
            SELECT e.id,HEX(e.clave),e.canal,COALESCE(c.cliente_id,m.empleado_id),m.id IS NOT NULL,
                   e.dispositivo,COALESCE(c.recurso,m.recurso),COALESCE(c.recurso_id,m.recurso_id),e.intentos+1
            FROM entregas_aviso e
            LEFT JOIN notificaciones_cliente c ON c.id=e.aviso_cliente
            LEFT JOIN notificaciones_empleado m ON m.id=e.aviso_empleado
            LEFT JOIN clientes u ON u.id=c.cliente_id
            LEFT JOIN empleados a ON a.id=m.empleado_id
            LEFT JOIN dispositivos_push d ON d.id=e.dispositivo AND d.cliente_id=c.cliente_id
            LEFT JOIN sesiones_cliente s ON s.id=d.sesion_id AND s.cliente_id=d.cliente_id
            JOIN preferencias_aviso p ON (p.cliente_id=c.cliente_id OR p.empleado_id=m.empleado_id)
             AND p.canal=e.canal AND p.tipo=COALESCE(c.tipo,m.tipo)
            WHERE e.id=? AND e.creado>NOW()-INTERVAL 24 HOUR AND p.habilitada=1
              AND (p.silencio_hasta IS NULL OR p.silencio_hasta<=NOW())
              AND ((u.is_active=1 AND u.email_verified=1) OR (a.is_active=1 AND a.email_verified=1))
              AND (e.canal='email' OR (d.baja IS NULL AND s.activa=1 AND s.expires_at>NOW()))
              AND (c.recurso IS NULL OR c.recurso NOT IN ('post','review_reply') OR EXISTS (
                SELECT 1 FROM publicaciones b JOIN clientes author ON author.id=b.cliente_id
                WHERE b.id=c.recurso_id AND b.deleted_at IS NULL AND b.estado='publicada' AND b.es_publica=1 AND author.email_verified=1 AND author.is_active=1
                  AND (author.private_account=0 OR author.id=c.cliente_id OR EXISTS (
                    SELECT 1 FROM seguidores f WHERE f.seguidor_id=c.cliente_id AND f.seguido_id=author.id))))
            """,(r,n)->new Envelope(r.getLong(1),r.getString(2),r.getString(3),r.getString(4),r.getBoolean(5),
                r.getString(6),r.getString(7),r.getString(8),r.getInt(9)),id);
        if(rows.isEmpty()){
            db.update("UPDATE entregas_aviso SET estado='cancelada',motivo='inelegible' WHERE id=?",id);
            return null;
        }
        db.update("UPDATE entregas_aviso SET estado='incierta',intentos=intentos+1,motivo='sin_confirmar' WHERE id=?",id);
        return rows.get(0);
    }
    private void finish(Envelope e,DeliveryEvents.Result result){
        String state=switch(result){
            case ACCEPTED -> "aceptada";
            case RETRYABLE -> e.attempt()<3?"pendiente":"agotada";
            case REJECTED, INVALID_DEVICE -> "cancelada";
        };
        db.update("UPDATE entregas_aviso SET estado=?,motivo=?,siguiente=TIMESTAMPADD(SECOND,?,NOW()) WHERE id=? AND estado='incierta'",
            state,result.name(),e.attempt()==1?30:120,e.id());
        if(result==DeliveryEvents.Result.INVALID_DEVICE && e.device()!=null)
            db.update("UPDATE dispositivos_push SET baja=NOW(6),cifrado=NULL,huella=NULL WHERE id=? AND baja IS NULL AND renovado<=(SELECT creado FROM entregas_aviso WHERE id=?)",e.device(),e.id());
    }
    @Scheduled(fixedDelay=3600000,initialDelay=60000)
    public void expire(){
        db.update("UPDATE dispositivos_push d JOIN sesiones_cliente s ON s.id=d.sesion_id SET baja=NOW(),cifrado=NULL,huella=NULL WHERE baja IS NULL AND (s.expires_at<=NOW() OR NOT (s.activa <=> 1) OR renovado<NOW()-INTERVAL 60 DAY)");
        db.update("UPDATE entregas_aviso SET estado='cancelada',motivo='vencida' WHERE estado='pendiente' AND creado<NOW()-INTERVAL 24 HOUR");
        db.update("DELETE FROM entregas_aviso WHERE estado IN ('aceptada','agotada','cancelada','incierta') AND creado<NOW()-INTERVAL 30 DAY LIMIT 500");
        db.update("DELETE FROM dispositivos_push WHERE baja<NOW()-INTERVAL 31 DAY AND NOT EXISTS (SELECT 1 FROM entregas_aviso WHERE dispositivo=dispositivos_push.id) LIMIT 500");
        for(String type:List.of("cliente","empleado"))
            db.update("DELETE FROM notificaciones_"+type+" WHERE archivada=1 AND created_at<NOW()-INTERVAL 31 DAY AND NOT EXISTS (SELECT 1 FROM entregas_aviso WHERE aviso_"+type+"=notificaciones_"+type+".id) LIMIT 500");
    }
}
