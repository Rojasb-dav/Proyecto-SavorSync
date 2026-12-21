package co.edu.umb.foodies.backend.controller;

import co.edu.umb.foodies.backend.model.Notification;
import co.edu.umb.foodies.backend.model.Pqrs;
import co.edu.umb.foodies.backend.repository.NotificationRepository;
import co.edu.umb.foodies.backend.repository.PqrsRepository;
import co.edu.umb.foodies.backend.service.IdentityService;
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

    @GetMapping
    public ResponseEntity<List<Pqrs>> getAllPqrs(@RequestParam(required = false) String userId,
                                                  HttpServletRequest request) {
        if (request.isUserInRole("MODERADOR") || request.isUserInRole("ADMIN_SISTEMA")) {
            return ResponseEntity.ok(userId == null || userId.isBlank()
                    ? pqrsRepository.findAll() : pqrsRepository.findByClienteId(userId));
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

                Notification n = Notification.builder()
                        .id(UUID.randomUUID().toString())
                        .clienteId(p.getClienteId())
                        .type(Notification.NotificationType.pqrs).resource("pqrs").resourceId(p.getId())
                        .title("Actualización de PQRS: " + p.getEstado())
                        .body("Tu caso '" + p.getAsunto() + "' ha sido " + p.getEstado() + ". Respuesta: " + (p.getRespuesta() != null ? p.getRespuesta() : "En gestión interna."))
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
