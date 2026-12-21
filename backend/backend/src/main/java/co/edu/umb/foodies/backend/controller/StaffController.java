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

    @GetMapping("/staff")
    public Map<String,Object> queue(){
        return Map.of("metrics",db.queryForMap("""
           SELECT (SELECT COUNT(*) FROM clientes WHERE is_active=1) AS clientes,
           (SELECT COUNT(*) FROM restaurantes WHERE estado='activo' AND deactivated_at IS NULL) AS locales,
           (SELECT COUNT(*) FROM reportes_contenido WHERE estado='pendiente') AS pendientes,
           (SELECT COUNT(*) FROM acciones_moderacion) AS actuaciones
           """),
           "reports",db.queryForList("""
               SELECT r.id,r.motivo,r.descripcion,r.tipo_contenido,r.created_at,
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
               WHERE r.estado='pendiente' ORDER BY spam DESC,r.created_at
               """),
           "history",db.queryForList("""
              SELECT a.accion,a.notas,a.created_at,a.reporte_id,e.username
              FROM acciones_moderacion a JOIN empleados e ON e.id=a.empleado_id ORDER BY a.created_at DESC
              """));
    }

    public record Decision(String action,String note){}
    @PutMapping("/staff/{id}")
    public void resolve(Principal user,@PathVariable String id,@RequestBody Decision body){
        String action=body.action();
        if(action==null||!Set.of("aprobado","oculto","eliminado","advertido").contains(action)||
            body.note()==null||body.note().isBlank()||body.note().length()>1000)
            throw new ResponseStatusException(BAD_REQUEST);
        var rows=db.queryForList("SELECT tipo_contenido,contenido_id FROM reportes_contenido WHERE id=? AND estado='pendiente' FOR UPDATE",id);
        if(rows.isEmpty())throw new ResponseStatusException(CONFLICT);
        var report=rows.get(0);
        String type=report.get("tipo_contenido").toString();
        String item=report.get("contenido_id").toString();
        if(action.equals("advertido")){
            String source=switch(type){
                case "publicacion" -> "SELECT cliente_id FROM publicaciones WHERE id=?";
                case "comentario" -> "SELECT cliente_id FROM comentarios WHERE id=?";
                default -> "SELECT owner_id FROM restaurantes WHERE id=?";
            };
            String owner=db.queryForObject(source,String.class,item);
            db.update("""
                INSERT INTO notificaciones_cliente(id,cliente_id,tipo,titulo,mensaje,canal)
                VALUES(UUID(),?,'pqrs','Aviso de moderación','Revisa las normas de contenido de tu cuenta','in_app')
                """,owner);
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
    }
}
