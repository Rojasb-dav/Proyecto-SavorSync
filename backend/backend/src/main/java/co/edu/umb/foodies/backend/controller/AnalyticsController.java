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

    private static final String EVENTS="""
        WITH reviews AS (SELECT p.id,p.created_at,p.calificacion
        """+BusinessAccess.PUBLIC_REVIEWS+"""
        ), activity AS (
        SELECT fecha dia,visitas_perfil visitas,0 likes,0 comentarios,0 resenas,NULL calificacion,0 favoritos,0 reservas
          FROM analiticas_restaurante WHERE restaurante_id=?
        UNION ALL SELECT DATE(l.created_at),0,1,0,0,NULL,0,0 FROM likes l JOIN reviews p ON p.id=l.publicacion_id
        UNION ALL SELECT DATE(m.created_at),0,0,1,0,NULL,0,0 FROM comentarios m JOIN reviews p ON p.id=m.publicacion_id WHERE m.estado='activo'
        UNION ALL SELECT DATE(created_at),0,0,0,1,calificacion,0,0 FROM reviews
        UNION ALL SELECT DATE(created_at),0,0,0,0,NULL,1,0 FROM cliente_restaurante_favorito WHERE restaurante_id=?
        UNION ALL SELECT DATE(created_at),0,0,0,0,NULL,0,1 FROM reservas WHERE restaurante_id=? AND estado<>'cancelada'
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

    private LocalDate start(LocalDate from,LocalDate to){
        if(to.isBefore(from)||from.getYear()<1900||to.getYear()>9999)throw new ResponseStatusException(BAD_REQUEST);
        return from.minusDays(to.toEpochDay()-from.toEpochDay()+1);
    }

    @GetMapping("/business/{id}/analytics")
    public Map<String,Object> dashboard(Principal user,@PathVariable String id,@RequestParam LocalDate from,@RequestParam LocalDate to){
        access.require(id,user.getName());
        var previous=start(from,to);
        return Map.of("current",totals(id,from,to),"previous",totals(id,previous,from.minusDays(1)),
            "trend",db.queryForList(EVENTS+"SELECT dia,"+TOTALS+" GROUP BY dia ORDER BY dia",id,id,id,id,from,to),
            "schedule",db.queryForList("SELECT frecuencia,siguiente FROM informes_programados WHERE restaurante_id=?",id),
            "files",db.queryForList("SELECT desde,hasta FROM informes_generados WHERE restaurante_id=? ORDER BY hasta DESC",id));
    }

    private byte[] render(String id,String format,LocalDate from,LocalDate to){
        var previous=start(from,to);
        return ReportFiles.render(format,from.toString(),to.toString(),totals(id,from,to),totals(id,previous,from.minusDays(1)));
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
        return ResponseEntity.ok().header("Content-Disposition","attachment; filename=informe-"+from+"."+format)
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
        LocalDate next=LocalDate.now().plusDays(1);
        db.update("""
            INSERT INTO informes_programados(restaurante_id,frecuencia,siguiente) VALUES(?,?,?)
            ON DUPLICATE KEY UPDATE frecuencia=?,siguiente=?
            """,id,frequency,next,frequency,next);
    }

    @Scheduled(fixedDelay=3600000,initialDelay=120000)
    public void daily(){generate(LocalDate.now());}

    public void generate(LocalDate today){
        for(var row:db.queryForList("""
             SELECT s.restaurante_id,s.frecuencia,CAST(s.siguiente AS CHAR) due
             FROM informes_programados s JOIN restaurantes r ON r.id=s.restaurante_id
             WHERE s.siguiente<=? AND r.deactivated_at IS NULL FOR UPDATE
             """,today)){
            String id=row.get("restaurante_id").toString();
            boolean weekly="semanal".equals(row.get("frecuencia"));
            var due=LocalDate.parse(row.get("due").toString());
            var from=weekly?due.minusWeeks(1):due.minusMonths(1);
            var to=due.minusDays(1);
            boolean existing=!db.queryForList("SELECT 1 FROM informes_generados WHERE restaurante_id=? AND desde=? AND hasta=?",
                  id,from,to).isEmpty();
            int inserted=db.update("""
                INSERT INTO informes_generados(restaurante_id,desde,hasta,contenido) VALUES(?,?,?,?)
                ON DUPLICATE KEY UPDATE hasta=hasta
                """,id,from,to,render(id,"pdf",from,to));
            if(!existing && inserted==1)delivery.queue(co.edu.umb.foodies.backend.service.DeliveryEvents.Kind.REPORT,
                db.queryForObject("SELECT owner_id FROM restaurantes WHERE id=?",String.class,id),id+"/"+from+"/"+to);
            db.update("UPDATE informes_programados SET siguiente=? WHERE restaurante_id=?",weekly?due.plusWeeks(1):due.plusMonths(1),id);
        }
    }
}
