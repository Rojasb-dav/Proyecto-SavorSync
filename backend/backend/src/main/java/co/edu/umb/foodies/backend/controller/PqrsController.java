package co.edu.umb.foodies.backend.controller;

import co.edu.umb.foodies.backend.model.Notification;
import co.edu.umb.foodies.backend.model.Pqrs;
import co.edu.umb.foodies.backend.repository.NotificationRepository;
import co.edu.umb.foodies.backend.repository.PqrsRepository;
import co.edu.umb.foodies.backend.service.IdentityService;
import co.edu.umb.foodies.backend.service.RestaurantRecoveryService;
import org.springframework.transaction.annotation.Transactional;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/pqrs")
@RequiredArgsConstructor
public class PqrsController {

    private final PqrsRepository pqrsRepository;
    private final NotificationRepository notificationRepository;
    @org.springframework.beans.factory.annotation.Autowired
    private co.edu.umb.foodies.backend.service.DeliveryEvents delivery;

    @org.springframework.beans.factory.annotation.Autowired
    private org.springframework.jdbc.core.JdbcTemplate db;

    @GetMapping
    public ResponseEntity<List<Pqrs>> getAllPqrs(@RequestParam(required = false) String userId,
                                                  HttpServletRequest request) {
        if (request.isUserInRole("MODERADOR") || request.isUserInRole("ADMIN_SISTEMA")) {
            var cases=userId == null || userId.isBlank()?pqrsRepository.findAll():pqrsRepository.findByClienteId(userId);
            var labels=new java.util.HashMap<String,String>();
            if(!cases.isEmpty()) db.query("""
                SELECT p.id, CONCAT_WS(' ',c.full_name,CONCAT('@',c.username)),CONCAT_WS(' ',e.full_name,CONCAT('@',e.username))
                FROM pqrs p JOIN clientes c ON c.id=p.cliente_id LEFT JOIN empleados e ON e.id=p.empleado_id
                WHERE (? IS NULL OR p.cliente_id=?)
                """,(org.springframework.jdbc.core.RowCallbackHandler) row -> {
                    labels.put(row.getString(1),row.getString(2));
                    labels.put("agent"+row.getString(1),row.getString(3));
                },userId==null||userId.isBlank()?null:userId,userId);
            for(var p:cases){
                p.setCustomerLabel(labels.get(p.getId()));
                if(p.getEmpleadoId()!=null)p.setAgentLabel(labels.get("agent"+p.getId()));
            }
            return ResponseEntity.ok(cases);
        }
        String owner = request.getUserPrincipal().getName();
        if (userId != null && !userId.isBlank() && !owner.equals(userId)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "No puedes consultar PQRS ajenas");
        }
        return ResponseEntity.ok(pqrsRepository.findByClienteId(owner));
    }

    @PostMapping
    @Transactional
    public ResponseEntity<Pqrs> createPqrs(@RequestBody Pqrs pqrs, HttpServletRequest request) {
        if (pqrs.getTipo()==null || pqrs.getAsunto()==null || pqrs.getAsunto().isBlank() ||
                pqrs.getAsunto().length()>150 || pqrs.getDescripcion()==null || pqrs.getDescripcion().isBlank())
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
        if (IdentityService.isRestaurantRequest(pqrs.getAsunto().trim())) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Usa la solicitud de restaurante desde tu perfil");
        }
        if (RestaurantRecoveryService.isRecoveryRequest(pqrs.getAsunto())) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Usa «¿Olvidaste tu contraseña?» para esta solicitud");
        }
        var created = Pqrs.builder()
                .clienteId(request.getUserPrincipal().getName())
                .tipo(pqrs.getTipo())
                .asunto(pqrs.getAsunto().trim())
                .descripcion(pqrs.getDescripcion())
                .estado(Pqrs.PqrsStatus.recibida)
                .build();
        Pqrs saved = pqrsRepository.saveAndFlush(created);
        notificationRepository.save(Notification.builder().clienteId(saved.getClienteId()).resource("pqrs").resourceId(saved.getId())
                .type(Notification.NotificationType.pqrs).title("Solicitud recibida")
                .body("Radicado " + saved.getId()).build());
        notificationRepository.notifyStaffOfCase(saved.getId());
        delivery.queue(co.edu.umb.foodies.backend.service.DeliveryEvents.Kind.TICKET,saved.getClienteId(),saved.getId());
        return ResponseEntity.status(HttpStatus.CREATED).body(saved);
    }

    @Transactional
    @PutMapping("/{id}")
    public ResponseEntity<Pqrs> updatePqrsStatus(@PathVariable String id, @RequestBody Pqrs body,
                                                 HttpServletRequest request) {
        return pqrsRepository.findByIdForUpdate(id).map(p -> {
            if (RestaurantRecoveryService.SUBJECT.equals(p.getAsunto())) {
                throw new ResponseStatusException(HttpStatus.CONFLICT, "Usa Aprobar recuperación o Rechazar");
            }
            if (IdentityService.isRestaurantRequest(p.getAsunto()) && !request.isUserInRole("ADMIN_SISTEMA")) {
                throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Esta solicitud requiere administración del sistema");
            }

            Pqrs.PqrsStatus oldStatus = p.getEstado();
            String actor=request.getUserPrincipal().getName();
            if (p.getEmpleadoId()!=null && !actor.equals(p.getEmpleadoId()) && !request.isUserInRole("ADMIN_SISTEMA"))
                throw new ResponseStatusException(HttpStatus.FORBIDDEN);
            if (body.getEstado()==null || body.getEstado().ordinal()!=oldStatus.ordinal()+1)
                throw new ResponseStatusException(HttpStatus.CONFLICT);
            if (body.getEstado()==Pqrs.PqrsStatus.resuelta &&
                    (body.getRespuesta()==null || body.getRespuesta().isBlank()))
                throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
            p.setEstado(body.getEstado());
            if(body.getRespuesta()!=null && !body.getRespuesta().isBlank()) p.setRespuesta(body.getRespuesta().trim());
            {
                p.setEmpleadoId(actor);
                if (p.getFechaGestion()==null) p.setFechaGestion(LocalDateTime.now());
                if (p.getEstado()==Pqrs.PqrsStatus.cerrada) p.setFechaCierre(LocalDateTime.now());

                String message=switch(p.getEstado()){
                    case en_gestion -> "Tu caso está en gestión.";
                    case resuelta -> "Tu caso ha sido resuelto.";
                    case cerrada -> "Tu caso ha sido cerrado.";
                    default -> "Hemos recibido tu caso.";
                };
                Notification n = Notification.builder()
                        .id(UUID.randomUUID().toString())
                        .clienteId(p.getClienteId())
                        .type(Notification.NotificationType.pqrs).resource("pqrs").resourceId(p.getId())
                        .title("Actualización de PQRS")
                        .body(message+" Consulta el historial en Soporte / PQRS.")
                        .read(false)
                        .channel(Notification.Channel.in_app)
                        .createdAt(LocalDateTime.now())
                        .build();
                notificationRepository.save(n);
            delivery.queue(co.edu.umb.foodies.backend.service.DeliveryEvents.Kind.TICKET,p.getClienteId(),p.getId());
            }

            return ResponseEntity.ok(pqrsRepository.save(p));
        }).orElse(ResponseEntity.notFound().build());
    }
}
