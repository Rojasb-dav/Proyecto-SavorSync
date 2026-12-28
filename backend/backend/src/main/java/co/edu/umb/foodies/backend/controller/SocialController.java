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
public class SocialController {
    private final JdbcTemplate db;

    @GetMapping("/social/privacy")
    public Map<String,Object> privacy(Principal actor) {
        String id=actor.getName();
        return Map.of("privateAccount",db.queryForObject("SELECT private_account FROM clientes WHERE id=?",Boolean.class,id),
            "incoming",db.queryForList("""
                SELECT c.id,c.username FROM solicitudes_seguimiento s JOIN clientes c ON c.id=s.solicitante
                WHERE s.destino=? AND c.is_active=1 AND c.email_verified=1 ORDER BY s.created_at
                """,id),
            "outgoing",db.queryForList("""
                SELECT c.id,c.username FROM solicitudes_seguimiento s JOIN clientes c ON c.id=s.destino
                WHERE s.solicitante=? AND c.is_active=1 AND c.email_verified=1 ORDER BY s.created_at
                """,id),
            "following",db.queryForList("""
                SELECT c.id,c.username FROM seguidores s JOIN clientes c ON c.id=s.seguido_id
                WHERE s.seguidor_id=? ORDER BY c.username
                """,id));
    }

    @PutMapping("/social/privacy")
    public void change(Principal actor,@RequestParam boolean enabled) {
        db.update("UPDATE clientes SET private_account=? WHERE id=?",enabled,actor.getName());
        if (!enabled) db.update("DELETE FROM solicitudes_seguimiento WHERE destino=?",actor.getName());
    }

    @PutMapping("/social/requests/{id}")
    public void decide(Principal actor,@PathVariable String id,@RequestParam boolean approve) {
        String me=actor.getName();
        if(db.queryForList("""
              SELECT id FROM clientes WHERE id IN (?,?) AND is_active=1 AND email_verified=1
              ORDER BY id FOR UPDATE
              """,id,me).size()!=2 ||
           db.update("DELETE FROM solicitudes_seguimiento WHERE solicitante=? AND destino=?",id,me)!=1)
            throw new ResponseStatusException(NOT_FOUND);
        if (Boolean.FALSE.equals(db.queryForObject("SELECT private_account FROM clientes WHERE id=? FOR UPDATE",Boolean.class,me)))
            throw new ResponseStatusException(CONFLICT);
        if(approve) {
            db.update("INSERT INTO seguidores(id,seguidor_id,seguido_id) VALUES(UUID(),?,?)",id,me);
            db.update("""
                 INSERT INTO notificaciones_cliente(id,cliente_id,tipo,titulo,mensaje,canal)
                 VALUES(UUID(),?,'seguidor','Seguimiento','Solicitud de seguimiento aceptada','in_app')
                 """,id);
        }
    }

    @GetMapping("/social/revisions/{id}")
    public List<Map<String,Object>> revisions(Principal actor,@PathVariable String id) {
        return db.queryForList("""
              SELECT r.contenido,r.calificacion,r.fecha,CAST(r.fotos AS CHAR) fotos
              FROM revisiones_publicacion r JOIN publicaciones p ON p.id=r.publicacion_id
              WHERE p.id=? AND p.cliente_id=? AND p.deleted_at IS NULL ORDER BY r.id DESC
              """,id,actor.getName());
    }

    @GetMapping("/pqrs/{id}/history")
    public List<Map<String,Object>> history(jakarta.servlet.http.HttpServletRequest request,@PathVariable String id) {
        return db.queryForList("""
             SELECT h.estado,h.respuesta,h.fecha,UNIX_TIMESTAMP(h.fecha) AS epoch FROM historial_pqrs h JOIN pqrs p ON p.id=h.pqrs_id
             WHERE p.id=? AND (p.cliente_id=? OR ?) ORDER BY h.id
             """,id,request.getUserPrincipal().getName(),request.isUserInRole("ADMIN_SISTEMA")||request.isUserInRole("MODERADOR"));
    }
}
