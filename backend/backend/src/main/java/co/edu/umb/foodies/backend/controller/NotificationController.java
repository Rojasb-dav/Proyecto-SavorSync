package co.edu.umb.foodies.backend.controller;

import co.edu.umb.foodies.backend.model.Notification;
import co.edu.umb.foodies.backend.repository.NotificationRepository;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/v1/notifications")
@RequiredArgsConstructor
public class NotificationController {

    private final NotificationRepository notificationRepository;
    private final org.springframework.jdbc.core.JdbcTemplate db;

    private boolean internal(HttpServletRequest r) {
        return r.isUserInRole("MODERADOR") || r.isUserInRole("ADMIN_SISTEMA");
    }

    @PutMapping("/read-all")
    @Transactional
    public void readAll(HttpServletRequest r) {
        db.update(internal(r)
            ? "UPDATE notificaciones_empleado SET leida=1 WHERE empleado_id=?"
            : "UPDATE notificaciones_cliente SET leida=1 WHERE cliente_id=?",r.getUserPrincipal().getName());
    }

    @DeleteMapping
    @Transactional
    public void clear(HttpServletRequest r) {
        db.update(internal(r)
            ? "UPDATE notificaciones_empleado SET archivada=1 WHERE archivada=0 AND empleado_id=?"
            : "UPDATE notificaciones_cliente SET archivada=1 WHERE cliente_id=?",r.getUserPrincipal().getName());
    }

    @GetMapping
    public ResponseEntity<?> getNotifications(@RequestParam(required = false) String userId,
                                                                  HttpServletRequest request) {
        String owner = request.getUserPrincipal().getName();
        if (userId != null && !owner.equals(userId)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "No puedes consultar notificaciones ajenas");
        }
        if (internal(request)) return ResponseEntity.ok(db.queryForList("""
            SELECT id,empleado_id AS userId,tipo AS `type`,titulo AS title,mensaje AS body,
                   evento AS eventId,recurso AS resource,recurso_id AS resourceId,leida AS `read`,created_at AS createdAt,UNIX_TIMESTAMP(created_at) AS createdEpoch
            FROM notificaciones_empleado WHERE archivada=0 AND empleado_id=? ORDER BY created_at DESC,id
            """,owner));
        var items=notificationRepository.findByClienteId(owner);
        return ResponseEntity.ok(items.stream().filter(n->!n.isArchived()).sorted(java.util.Comparator.comparing(
                Notification::getCreatedAt,java.util.Comparator.nullsLast(java.util.Comparator.reverseOrder()))).toList());
    }

    @PostMapping
    public ResponseEntity<Notification> createNotification(@RequestBody Notification notification) {
        notification.setId(null);
        return ResponseEntity.status(HttpStatus.CREATED).body(notificationRepository.save(notification));
    }

    @Transactional
    @PutMapping("/{id}/read")
    public ResponseEntity<?> markRead(@PathVariable String id, HttpServletRequest request) {
        String owner = request.getUserPrincipal().getName();
        if (internal(request)) {
            if(db.queryForList("SELECT id FROM notificaciones_empleado WHERE id=? AND empleado_id=? FOR UPDATE",id,owner).isEmpty())
                return ResponseEntity.notFound().build();
            db.update("UPDATE notificaciones_empleado SET leida=1 WHERE id=? AND empleado_id=?",id,owner);
            return ResponseEntity.ok().build();
        }
        return notificationRepository.findByIdAndClienteId(id, owner).map(n -> {
            n.setRead(true);
            return ResponseEntity.ok(n);
        }).orElse(ResponseEntity.notFound().build());
    }

    @Transactional
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> deleteNotification(@PathVariable String id, HttpServletRequest request) {
        String owner = request.getUserPrincipal().getName();
        if(internal(request)) {
            if(db.update("UPDATE notificaciones_empleado SET archivada=1 WHERE archivada=0 AND id=? AND empleado_id=?",id,owner)!=1)
                return ResponseEntity.notFound().build();
            return ResponseEntity.noContent().build();
        }
        var notification = notificationRepository.findByIdAndClienteId(id, owner)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Notificación no encontrada"));
        db.update("UPDATE notificaciones_cliente SET archivada=1 WHERE id=? AND cliente_id=?",id,owner);
        return ResponseEntity.noContent().build();
    }
}
