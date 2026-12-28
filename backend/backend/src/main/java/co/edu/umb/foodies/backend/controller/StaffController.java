package co.edu.umb.foodies.backend.controller;

import java.security.Principal;
import java.util.*;
import java.time.*;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import static org.springframework.http.HttpStatus.*;

@RestController
@RequiredArgsConstructor
@RequestMapping("/api/v1")
@Transactional
public class StaffController {
    private final JdbcTemplate db;

    @GetMapping("/personnel")
    public List<Map<String,Object>> personnel(){
        return db.queryForList("SELECT id,username,full_name,is_active,email_verified FROM empleados WHERE cargo='moderador' ORDER BY username");
    }

    public record Moderator(String name,Boolean active){}
    @PutMapping("/personnel/{id}")
    public void edit(@PathVariable String id,@RequestBody Moderator body){
        if(body.name()==null || body.name().isBlank() || body.name().length()>100 || body.active()==null)
            throw new ResponseStatusException(BAD_REQUEST);
        if(db.update("UPDATE empleados SET full_name=?,is_active=? WHERE id=? AND cargo='moderador'",
                     body.name().trim(),body.active(),id)!=1) throw new ResponseStatusException(NOT_FOUND);
    }

    @GetMapping("/staff/export")
    public org.springframework.http.ResponseEntity<byte[]> export(@RequestParam LocalDate from,@RequestParam LocalDate to,
            @RequestParam String format,@RequestParam(required=false) String type,@RequestParam(required=false) String state){
        if(to.isBefore(from)||to.toEpochDay()-from.toEpochDay()>366||to.getYear()>9998||from.getYear()<1900||
           !Set.of("pdf","xlsx").contains(format)||type!=null&&!Set.of("publicacion","comentario","restaurante").contains(type)||
           state!=null&&!Set.of("pendiente","revisado","resuelto").contains(state))throw new ResponseStatusException(BAD_REQUEST);
        var zone=ZoneId.of("America/Bogota");
        var records=db.queryForList("""
           SELECT r.id,r.contenido_id,a.notas,r.tipo_contenido,r.estado,COALESCE(a.accion,'pendiente') resultado,
             COALESCE(e.username,'-') responsable,
             UNIX_TIMESTAMP(COALESCE(a.created_at,r.created_at)) instante
           FROM reportes_contenido r LEFT JOIN acciones_moderacion a ON a.reporte_id=r.id
           LEFT JOIN empleados e ON a.empleado_id=e.id
           WHERE COALESCE(a.created_at,r.created_at)>=FROM_UNIXTIME(?) AND COALESCE(a.created_at,r.created_at)<FROM_UNIXTIME(?)
             AND (? IS NULL OR r.tipo_contenido=?) AND (? IS NULL OR r.estado=?)
           ORDER BY instante,r.id LIMIT 2001
           """,from.atStartOfDay(zone).toEpochSecond(),to.plusDays(1).atStartOfDay(zone).toEpochSecond(),type,type,state,state);
        if(records.size()>2000)throw new ResponseStatusException(org.springframework.http.HttpStatus.valueOf(413));

        return org.springframework.http.ResponseEntity.ok().header("Content-Disposition","attachment; filename=moderacion-"+from+"-"+to+"-"+LocalDate.now(zone)+"."+format)
            .header("Content-Type",format.equals("pdf")?"application/pdf":"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")
            .body(co.edu.umb.foodies.backend.service.ReportFiles.moderation(format,from,to,records));
    }

    public record Reason(String reason){}

    @PutMapping("/staff/sanctions/{report}/lift")
    public void lift(java.security.Principal user,@PathVariable String report,@RequestBody Reason request){
        String reason=Objects.toString(request.reason(),"").trim();
        if(reason.isEmpty()||reason.length()>500)throw new ResponseStatusException(BAD_REQUEST);
        if(db.queryForList("SELECT id FROM empleados WHERE id=? AND is_active=1 AND cargo='admin_sistema' FOR UPDATE",user.getName()).isEmpty())
            throw new ResponseStatusException(FORBIDDEN);
        if(!finish(report,user.getName(),reason))throw new ResponseStatusException(CONFLICT);
    }

    private boolean finish(String report,String staff,String reason){
        var ids=db.queryForList("SELECT cliente_id FROM sanciones_cliente WHERE reporte_id=?",String.class,report);
        if(ids.isEmpty())return false;
        String id=ids.get(0);
        db.queryForList("SELECT id FROM clientes WHERE id=? FOR UPDATE",id);
        int n=db.update("""
            UPDATE sanciones_cliente SET finalizada_at=UTC_TIMESTAMP(6),levantada_por=?,motivo_cierre=?
             WHERE reporte_id=? AND finalizada_at IS NULL AND
                ((? IS NULL AND hasta<=UTC_TIMESTAMP(6)) OR (? IS NOT NULL AND hasta>UTC_TIMESTAMP(6)))
            """,staff,reason,report,staff,staff);
        if(n!=1)return false;
        if(db.queryForList("SELECT reporte_id FROM sanciones_cliente WHERE cliente_id=? AND finalizada_at IS NULL FOR UPDATE",id).isEmpty()){
            db.update("""
                UPDATE clientes SET is_active=IF(email_verified=1 AND rol='foodie',1,is_active),bloqueo_temporal=0
                WHERE id=? AND bloqueo_temporal=1
                """,id);
        }
        db.update("""
            INSERT INTO notificaciones_cliente(id,cliente_id,tipo,titulo,mensaje,canal,recurso,recurso_id)
            VALUES(UUID(),?,'moderacion','Fin de la suspensión',?,'in_app','moderation',?)
            """,id,(staff==null?"Venció la suspensión.":"Administración levantó la suspensión.")+" Si necesitas ayuda, consulta Soporte / PQRS.",report);
        return true;
    }

    @org.springframework.scheduling.annotation.Scheduled(fixedDelay=60000)
    public void expireSanctions(){
        for(String id:db.queryForList("SELECT reporte_id FROM sanciones_cliente WHERE finalizada_at IS NULL AND hasta<=UTC_TIMESTAMP(6) ORDER BY cliente_id LIMIT 100",String.class))
            finish(id,null,"Vencimiento automático");
    }

    @GetMapping("/staff/sanctions")
    public List<Map<String,Object>> sanctions(){
        return db.queryForList("""
          SELECT s.reporte_id,s.cliente_id,c.username,s.motivo_cierre,e.username cierre,
              TIMESTAMPDIFF(SECOND,UTC_TIMESTAMP(),s.hasta) restante,
              TIMESTAMPDIFF(SECOND,'1970-01-01',s.hasta) fin,
              TIMESTAMPDIFF(SECOND,'1970-01-01',s.finalizada_at) finalizada,
              CONCAT('Incumplimiento de normas en ',r.tipo_contenido) motivo
          FROM sanciones_cliente s JOIN clientes c ON c.id=s.cliente_id
          JOIN reportes_contenido r ON r.id=s.reporte_id LEFT JOIN empleados e ON e.id=s.levantada_por
          ORDER BY s.finalizada_at IS NULL DESC,s.desde DESC
          """);
    }


    @GetMapping("/staff")
    public Map<String,Object> queue(){
        return Map.of("metrics",db.queryForMap("""
           SELECT (SELECT COUNT(*) FROM clientes WHERE is_active=1) AS clientes,
           (SELECT COUNT(*) FROM restaurantes WHERE estado='activo' AND deactivated_at IS NULL) AS locales,
           (SELECT COUNT(*) FROM reportes_contenido WHERE estado='pendiente') AS pendientes,
           (SELECT COUNT(*) FROM reportes_contenido WHERE estado='revisado') AS escalados,
           (SELECT COUNT(*) FROM reportes_contenido WHERE estado='resuelto') AS resueltos,
           (SELECT COUNT(*) FROM acciones_moderacion) AS actuaciones
           """),
           "reports",db.queryForList("""
               SELECT r.id,r.estado,UNIX_TIMESTAMP(r.created_at) epoch,
                (SELECT a.notas FROM acciones_moderacion a WHERE a.reporte_id=r.id AND a.accion='escalado' LIMIT 1) escalamiento,
                p.estado estado_publicacion,
                (SELECT COUNT(*) FROM sanciones_cliente s WHERE s.cliente_id=COALESCE(p.cliente_id,m.cliente_id)) sanciones,r.motivo,r.descripcion,r.tipo_contenido,r.created_at,
                COALESCE(IF(p.deleted_at IS NULL,p.contenido,NULL),IF(cp.deleted_at IS NULL,m.contenido,NULL),l.nombre) contenido,
                CASE WHEN m.id IS NOT NULL AND (SELECT COUNT(*) FROM comentarios d
                 WHERE d.cliente_id=m.cliente_id AND d.contenido=m.contenido AND d.estado='activo'
                 AND d.created_at BETWEEN m.created_at-INTERVAL 10 MINUTE AND m.created_at+INTERVAL 10 MINUTE)>=3
                THEN 1 ELSE 0 END spam
               FROM reportes_contenido r
               LEFT JOIN publicaciones p ON r.tipo_contenido='publicacion' AND r.contenido_id=p.id
               LEFT JOIN comentarios m ON r.tipo_contenido='comentario' AND r.contenido_id=m.id
               LEFT JOIN publicaciones cp ON cp.id=m.publicacion_id
               LEFT JOIN restaurantes l ON r.tipo_contenido='restaurante' AND r.contenido_id=l.id
               WHERE r.estado IN ('pendiente','revisado') ORDER BY spam DESC,r.created_at
               """),
           "history",db.queryForList("""
              SELECT a.accion,a.notas,a.created_at,UNIX_TIMESTAMP(a.created_at) epoch,a.reporte_id,e.username,e.full_name,
              r.estado,r.tipo_contenido
              FROM acciones_moderacion a JOIN empleados e ON e.id=a.empleado_id JOIN reportes_contenido r ON r.id=a.reporte_id ORDER BY a.created_at DESC
              """));
    }

    public record Decision(String action,String note){}
    @PutMapping("/staff/{id}")
    public void resolve(Principal user,@PathVariable String id,@RequestBody Decision body){
        String action=body.action();
        if(action==null||!Set.of("aprobado","oculto","eliminado","advertido","baneado","escalado").contains(action)||
            body.note()==null||body.note().isBlank()||body.note().length()>1000)
            throw new ResponseStatusException(BAD_REQUEST);
        // Mismo orden de bloqueo que un reporte nuevo: primero la publicación y después sus reportes.
        for(String post:db.queryForList("SELECT contenido_id FROM reportes_contenido WHERE id=? AND tipo_contenido='publicacion'",String.class,id))
            db.queryForList("SELECT id FROM publicaciones WHERE id=? FOR UPDATE",post);
        var rows=db.queryForList("SELECT estado,tipo_contenido,contenido_id FROM reportes_contenido WHERE id=? AND estado IN ('pendiente','revisado') FOR UPDATE",id);
        if(rows.isEmpty())throw new ResponseStatusException(CONFLICT);
        var report=rows.get(0);
        String type=report.get("tipo_contenido").toString();
        String item=report.get("contenido_id").toString();
        boolean admin=!db.queryForList("SELECT id FROM empleados WHERE id=? AND cargo='admin_sistema' AND is_active=1",user.getName()).isEmpty();
        if("revisado".equals(report.get("estado")) && (!admin||action.equals("escalado")))
            throw new ResponseStatusException(CONFLICT);
        if(action.equals("escalado")){
            db.update("UPDATE reportes_contenido SET estado='revisado' WHERE id=?",id);
            db.update("INSERT INTO acciones_moderacion(id,empleado_id,reporte_id,accion,notas) VALUES(UUID(),?,?,?,?)",
                user.getName(),id,action,body.note().trim());
            db.update("""
               INSERT INTO notificaciones_empleado(id,empleado_id,tipo,titulo,mensaje,canal,recurso,recurso_id)
               SELECT UUID(),id,'escalamiento','Reporte escalado','Revisa la sección Escalados de Moderación.','in_app','moderation',?
               FROM empleados WHERE cargo='admin_sistema' AND is_active=1 AND email_verified=1
               """,id);
            return;
        }
        if(action.equals("advertido")||action.equals("baneado")){
            String source=switch(type){
                case "publicacion" -> "SELECT cliente_id FROM publicaciones WHERE id=?";
                case "comentario" -> "SELECT cliente_id FROM comentarios WHERE id=?";
                default -> "SELECT owner_id FROM restaurantes WHERE id=?";
            };
            String owner=db.queryForObject(source,String.class,item);
            if(action.equals("baneado")){
                if(!admin)throw new ResponseStatusException(FORBIDDEN);
                if(db.update("UPDATE clientes SET is_active=0,bloqueo_temporal=1 WHERE id=? AND rol='foodie' AND is_active=1",owner)!=1)
                    throw new ResponseStatusException(CONFLICT);
                db.update("UPDATE sesiones_cliente SET activa=0 WHERE cliente_id=? AND activa=1",owner);
                db.update("""
                    INSERT INTO sanciones_cliente(reporte_id,cliente_id,empleado_id,desde,hasta)
                    VALUES(?,?,?,UTC_TIMESTAMP(6),UTC_TIMESTAMP(6)+INTERVAL 24 HOUR)
                    """,id,owner,user.getName());
            }
            db.update("""
                INSERT INTO notificaciones_cliente(id,cliente_id,tipo,titulo,mensaje,canal,recurso,recurso_id)
                VALUES(UUID(),?,'moderacion','Aviso de moderación',?,'in_app','moderation',?)
                """,owner,(action.equals("baneado")?"Suspensión de 24 horas":"Advertencia")+" por incumplimiento de normas en "+(type.equals("publicacion")?"una publicación":type.equals("comentario")?"un comentario":"un restaurante")+". Solicita revisión en Soporte / PQRS.",id);
        } else if(type.equals("publicacion")){
            if(action.equals("aprobado")){
                db.update("UPDATE publicaciones SET estado='publicada' WHERE id=? AND estado='en_revision' AND deleted_at IS NULL",item);
            } else if(db.update("""
                UPDATE publicaciones SET estado='oculta',es_publica=0,
                 deleted_at=IF(?='eliminado',CURRENT_TIMESTAMP,NULL) WHERE id=? AND deleted_at IS NULL
                """,action,item)!=1) throw new ResponseStatusException(CONFLICT);
        } else if(type.equals("comentario") && !action.equals("aprobado")){
            var post=db.queryForObject("SELECT publicacion_id FROM comentarios WHERE id=?",String.class,item);
            db.queryForList("SELECT id FROM publicaciones WHERE id=? FOR UPDATE",post);
            if(db.update("UPDATE comentarios SET estado=? WHERE id=? AND estado<>'eliminado'",action,item)!=1)
                throw new ResponseStatusException(CONFLICT);
            db.update("UPDATE publicaciones SET conteo_comentarios=(SELECT COUNT(*) FROM comentarios WHERE publicacion_id=? AND estado='activo') WHERE id=?",post,post);
        } else if(type.equals("restaurante") && !action.equals("aprobado")){
            if(!action.equals("oculto"))throw new ResponseStatusException(BAD_REQUEST);
            db.update("UPDATE restaurantes SET estado='suspendido' WHERE id=? AND deactivated_at IS NULL",item);
        }
        db.update("INSERT INTO acciones_moderacion(id,empleado_id,reporte_id,accion,notas) VALUES(UUID(),?,?,?,?)",
                  user.getName(),id,action,body.note().trim());
        db.update("UPDATE reportes_contenido SET estado='resuelto' WHERE id=?",id);
        if(type.equals("publicacion"))settle(user.getName(),item,action,body.note().trim(),admin);
    }

    /** Una decisión sobre la publicación cierra sus demás reportes; los escalados siguen siendo de administración. */
    private void settle(String staff,String post,String action,String note,boolean admin){
        String open="tipo_contenido='publicacion' AND contenido_id=? AND (estado='pendiente' OR ? AND estado='revisado')";
        if(Set.of("aprobado","oculto","eliminado").contains(action)){
            db.update("INSERT INTO acciones_moderacion(id,empleado_id,reporte_id,accion,notas) SELECT UUID(),?,id,?,? FROM reportes_contenido WHERE "+open,
                staff,action,note,post,admin);
            db.update("UPDATE reportes_contenido SET estado='resuelto' WHERE "+open,post,admin);
        } else if(db.queryForList("SELECT id FROM reportes_contenido WHERE "+open+" LIMIT 1",post,true).isEmpty()){
            // Se sancionó por el último reporte abierto: nadie más podría sacarla de revisión.
            db.update("UPDATE publicaciones SET estado='oculta',es_publica=0 WHERE id=? AND estado='en_revision'",post);
        }
    }
}
