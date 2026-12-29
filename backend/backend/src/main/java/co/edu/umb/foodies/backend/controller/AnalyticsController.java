package co.edu.umb.foodies.backend.controller;

import co.edu.umb.foodies.backend.service.BusinessAccess;
import co.edu.umb.foodies.backend.service.ReportFiles;
import org.springframework.http.ResponseEntity;
import org.springframework.scheduling.annotation.Scheduled;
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
public class AnalyticsController {
    private final JdbcTemplate db;
    private final BusinessAccess access;
    private final co.edu.umb.foodies.backend.service.DeliveryEvents delivery;

    // created_at se guarda en UTC. Bogotá es UTC-5 todo el año, así que el día local se obtiene restando 5 horas.
    private static final String EVENTS="""
        WITH reviews AS (SELECT p.id,p.created_at,p.calificacion
        """+BusinessAccess.PUBLIC_REVIEWS+"""
        ), activity AS (
        SELECT fecha dia,visitas_perfil visitas,0 likes,0 comentarios,0 resenas,NULL calificacion,0 favoritos,0 reservas
          FROM analiticas_restaurante WHERE restaurante_id=?
        UNION ALL SELECT DATE(l.created_at-INTERVAL 5 HOUR),0,1,0,0,NULL,0,0 FROM likes l JOIN reviews p ON p.id=l.publicacion_id
        UNION ALL SELECT DATE(m.created_at-INTERVAL 5 HOUR),0,0,1,0,NULL,0,0 FROM comentarios m JOIN reviews p ON p.id=m.publicacion_id WHERE m.estado='activo'
        UNION ALL SELECT DATE(created_at-INTERVAL 5 HOUR),0,0,0,1,calificacion,0,0 FROM reviews
        UNION ALL SELECT DATE(created_at-INTERVAL 5 HOUR),0,0,0,0,NULL,1,0 FROM cliente_restaurante_favorito WHERE restaurante_id=?
        UNION ALL SELECT DATE(created_at-INTERVAL 5 HOUR),0,0,0,0,NULL,0,1 FROM reservas WHERE restaurante_id=? AND estado<>'cancelada'
        )
        """;
    private static final String TOTALS="""
        COALESCE(SUM(visitas),0) visitas,COALESCE(SUM(likes),0) likes,COALESCE(SUM(comentarios),0) comentarios,
        COALESCE(SUM(resenas),0) resenas,ROUND(AVG(calificacion),2) calificacion,COALESCE(SUM(favoritos),0) favoritos,
        COALESCE(SUM(reservas),0) reservas FROM activity WHERE dia BETWEEN ? AND ?
        """;

    private Map<String,Object> totals(String id,LocalDate from,LocalDate to){
        return db.queryForMap(EVENTS+"SELECT "+TOTALS,id,id,id,id,from,to);
    }

    // Solo reservas completadas y consentimiento actual. Una persona cuenta una vez por dimensión.
    private List<Map<String,Object>> audience(String id,LocalDate from,LocalDate to){
        return db.queryForList("""
            WITH people AS (
              SELECT DISTINCT a.cliente_id,a.edad,a.genero,a.zona
              FROM consentimiento_analitica a JOIN reservas v ON v.cliente_id=a.cliente_id
              JOIN clientes c ON c.id=a.cliente_id
              WHERE v.restaurante_id=? AND v.estado='completada' AND v.fecha_reserva BETWEEN ? AND ?
                AND c.is_active=1 AND c.email_verified=1
            ), segments AS (
              SELECT 'Edad' dimension,edad segmento FROM people
              UNION ALL SELECT 'Zona',zona FROM people
              UNION ALL SELECT 'Género',genero FROM people
            )
            SELECT dimension,segmento,COUNT(*) personas FROM segments WHERE segmento IS NOT NULL
            GROUP BY dimension,segmento HAVING COUNT(*)>=5 ORDER BY dimension,segmento
            """,id,from,to);
    }

    private Map<String,Object> peers(String id,LocalDate from,LocalDate to){
        var rows=db.queryForList("""
            WITH peers AS (
             SELECT t.id,t.owner_id FROM restaurantes t JOIN restaurantes own ON own.id=?
             WHERE t.categoria=own.categoria AND own.categoria<>'' AND t.owner_id<>own.owner_id
              AND t.estado='activo' AND t.deactivated_at IS NULL
            ), reviews AS (
             SELECT p.id,p.restaurante_id,p.calificacion,p.created_at FROM publicaciones p
             JOIN peers t ON t.id=p.restaurante_id JOIN clientes c ON c.id=p.cliente_id
             WHERE p.es_publica=1 AND p.estado='publicada' AND p.deleted_at IS NULL AND c.private_account=0 AND c.is_active AND c.email_verified
            ), events AS (
             SELECT restaurante_id rid,fecha dia,visitas_perfil v,0 i,0 n,NULL score FROM analiticas_restaurante
             UNION ALL SELECT p.restaurante_id,DATE(l.created_at-INTERVAL 5 HOUR),0,1,0,NULL FROM likes l JOIN reviews p ON p.id=l.publicacion_id
             UNION ALL SELECT p.restaurante_id,DATE(m.created_at-INTERVAL 5 HOUR),0,1,0,NULL FROM comentarios m JOIN reviews p ON p.id=m.publicacion_id WHERE m.estado='activo'
             UNION ALL SELECT restaurante_id,DATE(created_at-INTERVAL 5 HOUR),0,0,1,calificacion FROM reviews
            ), totals AS (
             SELECT t.id,t.owner_id,COALESCE(SUM(v),0) v,COALESCE(SUM(i),0) i,COALESCE(SUM(n),0) n,AVG(score) score
             FROM peers t LEFT JOIN events e ON e.rid=t.id AND e.dia BETWEEN ? AND ? GROUP BY t.id,t.owner_id
            )
            SELECT ROUND(AVG(v),2) visitas, ROUND(AVG(i),2) interacciones,ROUND(AVG(n),2) resenas,
              IF(COUNT(DISTINCT IF(score IS NULL,NULL,owner_id))>=3,ROUND(AVG(score),2),NULL) calificacion
            FROM totals HAVING COUNT(DISTINCT owner_id)>=3
            """,id,from,to);
        return rows.isEmpty()?Map.of():rows.get(0);
    }

    private LocalDate start(LocalDate from,LocalDate to){
        if(to.isBefore(from)||from.getYear()<1900||to.getYear()>9999)throw new ResponseStatusException(BAD_REQUEST);
        return from.minusDays(to.toEpochDay()-from.toEpochDay()+1);
    }

    @GetMapping("/business/{id}/analytics")
    public Map<String,Object> dashboard(Principal user,@PathVariable String id,@RequestParam LocalDate from,@RequestParam LocalDate to){
        access.require(id,user.getName());
        return snapshot(id,from,to);
    }

    private Map<String,Object> snapshot(String id,LocalDate from,LocalDate to){
        var previous=start(from,to);
        var data=new HashMap<String,Object>(Map.of("bookings",db.queryForList("""
            SELECT fecha_reserva dia,estado,COUNT(*) cantidad,SUM(num_personas) personas,
                   SUM(IF(ingreso_at IS NOT NULL,num_personas,0)) ingresos FROM reservas
            WHERE restaurante_id=? AND fecha_reserva BETWEEN ? AND ?
            GROUP BY fecha_reserva,estado ORDER BY fecha_reserva,estado
            """,id,from,to),"audience",audience(id,from,to),"peers",peers(id,from,to),"current",totals(id,from,to),"previous",totals(id,previous,from.minusDays(1)),
            "trend",db.queryForList(EVENTS+"SELECT dia,"+TOTALS+" GROUP BY dia ORDER BY dia",id,id,id,id,from,to),
            "schedule",db.queryForList("SELECT frecuencia,siguiente FROM informes_programados WHERE restaurante_id=?",id),
            "files",db.queryForList("SELECT desde,hasta FROM informes_generados WHERE restaurante_id=? ORDER BY hasta DESC",id)));
        data.put("dishes",dishes(id,from,to));
        data.put("sample",sample(id,from,to));
        return data;
    }

    private List<Map<String,Object>> dishes(String id,LocalDate from,LocalDate to){
        return db.queryForList("""
            SELECT m.nombre,m.categoria,COUNT(*) aperturas,COUNT(DISTINCT i.cliente_id) personas
            FROM intereses_plato i JOIN menu_restaurante m ON m.id=i.plato_id
            WHERE i.restaurante_id=? AND i.dia BETWEEN ? AND ?
            GROUP BY m.id,m.nombre,m.categoria ORDER BY aperturas DESC,personas DESC,m.nombre,m.id LIMIT 5
            """,id,from,to);
    }

    // Solo totales para explicar qué falta. Ningún segmento se nombra por debajo del umbral.
    private Map<String,Object> sample(String id,LocalDate from,LocalDate to){
        return Map.of("peopleNeeded",5,"ownersNeeded",3,
            "people",db.queryForObject("""
                SELECT COUNT(DISTINCT a.cliente_id) FROM consentimiento_analitica a
                JOIN reservas v ON v.cliente_id=a.cliente_id JOIN clientes c ON c.id=a.cliente_id
                WHERE v.restaurante_id=? AND v.estado='completada' AND v.fecha_reserva BETWEEN ? AND ?
                  AND c.is_active=1 AND c.email_verified=1 AND COALESCE(a.edad,a.zona,a.genero) IS NOT NULL
                """,Integer.class,id,from,to),
            "owners",db.queryForObject("""
                SELECT COUNT(DISTINCT t.owner_id) FROM restaurantes t JOIN restaurantes own ON own.id=?
                WHERE t.categoria=own.categoria AND own.categoria<>'' AND t.owner_id<>own.owner_id
                  AND t.estado='activo' AND t.deactivated_at IS NULL
                """,Integer.class,id));
    }

    private byte[] render(String id,String format,LocalDate from,LocalDate to){
        return ReportFiles.business(format,name(id),from,to,snapshot(id,from,to));
    }

    private String name(String id){
        return db.queryForObject("SELECT nombre FROM restaurantes WHERE id=?",String.class,id);
    }

    @GetMapping("/business/{id}/export")
    public ResponseEntity<byte[]> export(Principal user,@PathVariable String id,@RequestParam LocalDate from,@RequestParam LocalDate to,
        @RequestParam String format,@RequestParam(defaultValue="false") boolean archive){
        access.require(id,user.getName());
        if(!Set.of("pdf","xlsx").contains(format)||archive&&!format.equals("pdf"))throw new ResponseStatusException(BAD_REQUEST);
        byte[] file;
        if(archive){
            var rows=db.queryForList("SELECT contenido FROM informes_generados WHERE restaurante_id=? AND desde=? AND hasta=?",byte[].class,id,from,to);
            if(rows.isEmpty())throw new ResponseStatusException(NOT_FOUND);
            file=rows.get(0);
        }else file=render(id,format,from,to);
        return ResponseEntity.ok().header("Content-Disposition","attachment; filename=informe-"+name(id).replaceAll("[^A-Za-z0-9_-]+","-")+"-"+from+"-"+to+"."+format)
             .header("Content-Type",format.equals("pdf")?"application/pdf":"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet").body(file);
    }

    @PutMapping("/business/{id}/schedule")
    public void schedule(Principal user,@PathVariable String id,@RequestParam String frequency){
        access.require(id,user.getName());
        if(frequency.equals("off")){
            db.update("DELETE FROM informes_programados WHERE restaurante_id=?",id);
            return;
        }
        if(!Set.of("semanal","mensual").contains(frequency))throw new ResponseStatusException(BAD_REQUEST);
        LocalDate next=LocalDate.now(ReportFiles.ZONE).plusDays(1);
        db.update("""
            INSERT INTO informes_programados(restaurante_id,frecuencia,siguiente,dia_ancla) VALUES(?,?,?,?)
            ON DUPLICATE KEY UPDATE siguiente=IF(frecuencia=?,siguiente,?),dia_ancla=IF(frecuencia=?,dia_ancla,?),frecuencia=?
            """,id,frequency,next,next.getDayOfMonth(),frequency,next,frequency,next.getDayOfMonth(),frequency);
    }

    @Scheduled(fixedDelay=3600000,initialDelay=120000)
    public void daily(){generate(LocalDate.now(ReportFiles.ZONE));}

    public void generate(LocalDate today){
        for(var row:db.queryForList("""
             SELECT s.restaurante_id,s.frecuencia,s.dia_ancla,CAST(s.siguiente AS CHAR) due
             FROM informes_programados s JOIN restaurantes r ON r.id=s.restaurante_id
             WHERE s.siguiente<=? AND r.deactivated_at IS NULL FOR UPDATE
             """,today)){
            String id=row.get("restaurante_id").toString();
            boolean weekly="semanal".equals(row.get("frecuencia"));
            var due=LocalDate.parse(row.get("due").toString());
            int anchor=row.get("dia_ancla") instanceof Number day?day.intValue():due.getDayOfMonth();
            // El ancla manda mientras explique el corte vigente; si no, el corte vigente la reemplaza.
            if(!due.equals(cut(YearMonth.from(due),anchor)))anchor=due.getDayOfMonth();
            var from=weekly?due.minusWeeks(1):cut(YearMonth.from(due).minusMonths(1),anchor);
            var to=due.minusDays(1);
            boolean existing=!db.queryForList("SELECT 1 FROM informes_generados WHERE restaurante_id=? AND desde=? AND hasta=?",
                  id,from,to).isEmpty();
            int inserted=db.update("""
                INSERT INTO informes_generados(restaurante_id,desde,hasta,contenido) VALUES(?,?,?,?)
                ON DUPLICATE KEY UPDATE hasta=hasta
                """,id,from,to,render(id,"pdf",from,to));
            if(!existing && inserted==1)delivery.queue(co.edu.umb.foodies.backend.service.DeliveryEvents.Kind.REPORT,
                db.queryForObject("SELECT owner_id FROM restaurantes WHERE id=?",String.class,id),id+"/"+from+"/"+to);
            db.update("UPDATE informes_programados SET siguiente=?,dia_ancla=? WHERE restaurante_id=?",
                weekly?due.plusWeeks(1):cut(YearMonth.from(due).plusMonths(1),anchor),anchor,id);
        }
    }

    /** Corte de un mes: el día elegido o el último disponible. El periodo va de un corte al día previo al siguiente. */
    static LocalDate cut(YearMonth month,int anchor){
        return month.atDay(Math.min(anchor,month.lengthOfMonth()));
    }
}
