package co.edu.umb.foodies.backend.controller;

import java.security.Principal;
import java.util.List;
import java.util.Map;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/v1")
@RequiredArgsConstructor
public class CommunityController {
    private final JdbcTemplate db;

    @GetMapping("/favorites")
    public List<String> favorites(Principal actor) {
        return db.queryForList("""
                SELECT f.restaurante_id FROM cliente_restaurante_favorito f
                JOIN restaurantes r ON r.id=f.restaurante_id
                WHERE f.cliente_id=? AND r.estado='activo' AND r.deactivated_at IS NULL
                ORDER BY f.created_at DESC
                """, String.class, actor.getName());
    }

    @PutMapping("/favorites/{id}")
    @Transactional
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void save(Principal actor, @PathVariable String id) {
        if (db.queryForList("""
                SELECT id FROM restaurantes WHERE id=? AND estado='activo'
                AND deactivated_at IS NULL FOR UPDATE
                """, String.class, id).isEmpty()) throw new ResponseStatusException(HttpStatus.NOT_FOUND);
        db.update("""
                INSERT INTO cliente_restaurante_favorito(id,cliente_id,restaurante_id)
                VALUES(UUID(),?,?) ON DUPLICATE KEY UPDATE id=id
                """, actor.getName(), id);
    }

    @DeleteMapping("/favorites/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void remove(Principal actor, @PathVariable String id) {
        db.update("DELETE FROM cliente_restaurante_favorito WHERE cliente_id=? AND restaurante_id=?",
                actor.getName(), id);
    }

    @GetMapping("/restaurants/{id}/promotions")
    public List<Map<String,Object>> promotions(@PathVariable String id) {
        return db.queryForList("""
                SELECT p.id,p.titulo,p.descripcion,p.tipo_descuento,p.valor_descuento,p.fecha_fin,p.evento
                FROM promociones_restaurante p JOIN restaurantes r ON r.id=p.restaurante_id
                WHERE r.id=? AND r.estado='activo' AND r.deactivated_at IS NULL AND p.activa=1
                  AND p.retirada_at IS NULL AND DATE(UTC_TIMESTAMP()-INTERVAL 5 HOUR) BETWEEN p.fecha_inicio AND p.fecha_fin ORDER BY p.fecha_fin,p.id
                """, id);
    }

    @GetMapping("/suggestions")
    public List<Map<String,Object>> suggestions(Principal actor) {
        return db.queryForList("""
                SELECT c.id,c.username,c.private_account,
                EXISTS(SELECT 1 FROM solicitudes_seguimiento a WHERE a.destino=c.id AND a.solicitante=?) AS pending
                FROM clientes c
                WHERE c.id<>? AND c.is_active=1 AND c.email_verified=1 AND c.rol='foodie'
                AND NOT EXISTS (SELECT 1 FROM seguidores s WHERE s.seguidor_id=? AND s.seguido_id=c.id)
                ORDER BY c.created_at DESC,c.id LIMIT 20
                """, actor.getName(), actor.getName(), actor.getName());
    }

    public record Report(String type, String id, String reason, String detail) {}

    @PostMapping("/reports")
    @Transactional
    @ResponseStatus(HttpStatus.CREATED)
    public void report(Principal actor, @RequestBody Report body) {
        if (body.type()==null || body.reason()==null || body.reason().isBlank() ||
                body.reason().length()>100 || body.detail()!=null && body.detail().length()>1000)
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
        String visible = """
                FROM publicaciones p JOIN clientes c ON c.id=p.cliente_id
                WHERE p.estado='publicada' AND p.es_publica=1 AND p.deleted_at IS NULL
                AND c.is_active=1 AND c.email_verified=1
                AND (c.private_account=0 OR c.id=? OR EXISTS
                  (SELECT 1 FROM seguidores s WHERE s.seguido_id=c.id AND s.seguidor_id=?))
                """;
        String sql = switch (body.type()) {
            case "restaurante" -> "SELECT id FROM restaurantes WHERE id=? AND estado='activo' AND deactivated_at IS NULL";
            case "publicacion" -> "SELECT p.id " + visible + " AND p.id=?";
            case "comentario" -> "SELECT p.id " + visible +
                    " AND EXISTS (SELECT 1 FROM comentarios m WHERE m.publicacion_id=p.id AND m.id=? AND m.estado='activo')";
            default -> throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
        };
        if (db.queryForList(sql + " FOR UPDATE", String.class, "restaurante".equals(body.type()) ?
                new Object[]{body.id()} : new Object[]{actor.getName(),actor.getName(),body.id()}).isEmpty())
            throw new ResponseStatusException(HttpStatus.NOT_FOUND);
        String reportId=java.util.UUID.randomUUID().toString();
        db.update("""
                INSERT INTO reportes_contenido(id,reporter_id,tipo_contenido,contenido_id,motivo,descripcion)
                VALUES(?,?,?,?,?,?)
                """, reportId,actor.getName(),body.type(),body.id(),body.reason().trim(),body.detail());
        boolean held="publicacion".equals(body.type()) && holdForReview(body.id());
        db.update("""
                INSERT INTO notificaciones_empleado(id,empleado_id,tipo,titulo,mensaje,canal,recurso,recurso_id)
                SELECT UUID(),id,?,?,?,'in_app','report',?
                FROM empleados WHERE is_active=1 AND email_verified=1
                """,held?"publicacion_revision":"nuevo_reporte",held?"Publicación en revisión":"Nuevo reporte",
                held?"Tres personas distintas la reportaron y salió del feed. Decide si se restaura."
                    :"Hay contenido pendiente de revisión",reportId);
    }

    private static final int REPORTERS_TO_HOLD=3;

    /** La publicación ya está bloqueada por report(). FOR SHARE lee los reportes confirmados mientras se esperaba. */
    private boolean holdForReview(String post) {
        Integer people=db.queryForObject("""
                SELECT COUNT(DISTINCT reporter_id) FROM reportes_contenido
                WHERE tipo_contenido='publicacion' AND contenido_id=? AND estado<>'resuelto' FOR SHARE
                """,Integer.class,post);
        return people>=REPORTERS_TO_HOLD &&
                db.update("UPDATE publicaciones SET estado='en_revision' WHERE id=? AND estado='publicada'",post)==1;
    }
}
