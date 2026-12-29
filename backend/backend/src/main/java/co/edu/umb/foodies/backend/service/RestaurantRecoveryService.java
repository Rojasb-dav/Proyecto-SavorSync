package co.edu.umb.foodies.backend.service;

import co.edu.umb.foodies.backend.model.PasswordResetToken;
import co.edu.umb.foodies.backend.model.Pqrs;
import co.edu.umb.foodies.backend.model.User;
import co.edu.umb.foodies.backend.repository.NotificationRepository;
import co.edu.umb.foodies.backend.repository.PqrsRepository;
import co.edu.umb.foodies.backend.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.text.Normalizer;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Locale;

/**
 * Recuperación de contraseña de un dueño de restaurante, con aprobación del personal.
 * El caso PQRS guarda el estado: recibida (por decidir), resuelta (aprobada) y cerrada (rechazada, usada o vencida).
 * Orden de bloqueo: primero la cuenta y después el caso.
 */
@Service
@RequiredArgsConstructor
public class RestaurantRecoveryService {
    public static final String SUBJECT = "Recuperación de contraseña de restaurante";
    static final int APPROVAL_HOURS = 24;

    private final UserRepository users;
    private final PqrsRepository pqrs;
    private final NotificationRepository notifications;
    private final AccountIdentityRegistry identities;
    private final EmailVerificationService challenges;
    private final ApplicationEventPublisher events;

    /** La cuenta llega bloqueada y con los límites de solicitud ya registrados. */
    @Transactional(propagation = Propagation.MANDATORY)
    public void request(User owner) {
        if (!Boolean.TRUE.equals(owner.getIsActive())) return;
        LocalDateTime now = LocalDateTime.now();
        List<Pqrs> open = pqrs.findByClienteIdAndAsuntoAndEstadoIn(owner.getId(), SUBJECT,
                List.of(Pqrs.PqrsStatus.recibida, Pqrs.PqrsStatus.resuelta));
        if (open.stream().anyMatch(ticket -> isUsableApproval(ticket, now))) {
            issueCode(owner);
            return;
        }
        if (open.stream().anyMatch(ticket -> ticket.getEstado() == Pqrs.PqrsStatus.recibida)) return;

        for (Pqrs expired : open) {
            close(expired, now, "La aprobación venció sin que se cambiara la contraseña.");
        }
        Pqrs created = pqrs.saveAndFlush(Pqrs.builder()
                .clienteId(owner.getId())
                .tipo(Pqrs.PqrsType.peticion)
                .asunto(SUBJECT)
                .descripcion("Cuenta: " + owner.getFullName() + " (@" + owner.getUsername() + "), "
                        + owner.getEmail() + ". Pide un código para cambiar su contraseña.")
                .estado(Pqrs.PqrsStatus.recibida)
                .build());
        notifications.notifyStaffOfCase(created.getId());
    }

    @Transactional
    public Pqrs approve(String requestId, String staffId) {
        User owner = lockOwner(requestId);
        Pqrs ticket = pendingForUpdate(requestId);
        if (owner.getRole() != User.Role.restaurant_admin || !Boolean.TRUE.equals(owner.getIsActive())
                || !identities.matchesForUpdate("client", owner.getId(), owner.getEmail(), owner.getUsername())) {
            throw new ResponseStatusException(HttpStatus.CONFLICT,
                    "La cuenta está desactivada o no admite esta recuperación.");
        }
        decide(ticket, staffId, Pqrs.PqrsStatus.resuelta,
                "Recuperación aprobada. El código se envió al correo del dueño.");
        Pqrs saved = pqrs.saveAndFlush(ticket);
        issueCode(owner);
        return saved;
    }

    @Transactional
    public Pqrs reject(String requestId, String staffId) {
        User owner = lockOwner(requestId);
        Pqrs ticket = pendingForUpdate(requestId);
        decide(ticket, staffId, Pqrs.PqrsStatus.cerrada, "Recuperación rechazada.");
        ticket.setFechaCierre(ticket.getFechaGestion());
        events.publishEvent(new SecurityEmailEvent(owner.getEmail(),
                "Solicitud de recuperación no aprobada en SavorSync",
                "No aprobamos la solicitud para recuperar la contraseña de tu cuenta de restaurante. "
                        + "Tu contraseña no cambió. Si la necesitas, puedes hacer una solicitud nueva."));
        return pqrs.saveAndFlush(ticket);
    }

    /** Tras cambiar la contraseña, ninguna solicitud anterior sirve para pedir otro código. */
    @Transactional(propagation = Propagation.MANDATORY)
    public void finish(User owner) {
        if (owner.getRole() != User.Role.restaurant_admin) return;
        LocalDateTime now = LocalDateTime.now();
        pqrs.findForUpdateByClienteId(owner.getId()).stream()
                .filter(ticket -> SUBJECT.equals(ticket.getAsunto()) && ticket.getEstado() != Pqrs.PqrsStatus.cerrada)
                .forEach(ticket -> close(ticket, now, "El dueño cambió la contraseña. Solicitud cerrada."));
    }

    /** Ignora mayúsculas, tildes y espacios, igual que la comparación de textos de la base. */
    public static boolean isRecoveryRequest(String subject) {
        return subject != null && fold(SUBJECT).equals(fold(subject));
    }

    private static String fold(String text) {
        return Normalizer.normalize(text, Normalizer.Form.NFKD).toLowerCase(Locale.ROOT)
                .replaceAll("[^\\p{L}\\p{N}]", "");
    }

    private static boolean isUsableApproval(Pqrs ticket, LocalDateTime now) {
        return ticket.getEstado() == Pqrs.PqrsStatus.resuelta && ticket.getFechaGestion() != null
                && ticket.getFechaGestion().plusHours(APPROVAL_HOURS).isAfter(now);
    }

    private User lockOwner(String requestId) {
        // Solo el identificador: cargar el caso antes de bloquear la cuenta dejaría en memoria un estado viejo.
        return pqrs.findOwnerId(requestId).flatMap(users::findByIdForUpdate)
                .orElseThrow(RestaurantRecoveryService::notFound);
    }

    private Pqrs pendingForUpdate(String requestId) {
        Pqrs ticket = pqrs.findByIdForUpdate(requestId)
                .filter(found -> SUBJECT.equals(found.getAsunto()) && found.getTipo() == Pqrs.PqrsType.peticion)
                .orElseThrow(RestaurantRecoveryService::notFound);
        if (ticket.getEstado() != Pqrs.PqrsStatus.recibida) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "La solicitud ya fue atendida.");
        }
        return ticket;
    }

    private static void decide(Pqrs ticket, String staffId, Pqrs.PqrsStatus state, String answer) {
        ticket.setEstado(state);
        ticket.setRespuesta(answer);
        ticket.setEmpleadoId(staffId);
        ticket.setFechaGestion(LocalDateTime.now());
    }

    private void close(Pqrs ticket, LocalDateTime now, String answer) {
        ticket.setEstado(Pqrs.PqrsStatus.cerrada);
        ticket.setRespuesta(answer);
        ticket.setFechaCierre(now);
        pqrs.save(ticket);
    }

    private void issueCode(User owner) {
        // Los límites cuentan al pedir la recuperación, nunca contra quien aprueba.
        challenges.issue(owner.getId(), owner.getEmail(), PasswordResetToken.IdentityType.client,
                PasswordResetToken.Purpose.PASSWORD_RESET, null, true);
    }

    private static ResponseStatusException notFound() {
        return new ResponseStatusException(HttpStatus.NOT_FOUND, "Solicitud no encontrada");
    }
}
