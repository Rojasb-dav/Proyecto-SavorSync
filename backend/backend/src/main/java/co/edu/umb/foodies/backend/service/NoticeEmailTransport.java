package co.edu.umb.foodies.backend.service;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;
import lombok.RequiredArgsConstructor;

/** Explicit opt-in. Security codes are dispatched separately, never through the outbox. */
@Component
@Profile("!test")
@ConditionalOnProperty(name="app.notices.email",havingValue="true")
@RequiredArgsConstructor
public class NoticeEmailTransport implements NoticeOutbox.Transport {
    private final JdbcTemplate db;
    private final BrevoSecurityEmailProvider brevo;

    @Override public boolean supports(String channel){return "email".equals(channel);}

    @Override public DeliveryEvents.Result send(NoticeOutbox.Envelope item){
        if(!supports(item.channel()))return DeliveryEvents.Result.REJECTED;
        var recipients=db.queryForList(item.staff()
            ?"SELECT email FROM empleados WHERE id=? AND is_active=1 AND email_verified=1"
            :"SELECT email FROM clientes WHERE id=? AND is_active=1 AND email_verified=1",String.class,item.account());
        if(recipients.size()!=1)return DeliveryEvents.Result.REJECTED;
        return dispatch(recipients.get(0),item.resource(),brevo);
    }

    static DeliveryEvents.Result dispatch(String address,String resource,SecurityEmailProvider provider){
        String subject=switch(java.util.Objects.toString(resource,"")){
            case "pqrs" -> "Actualización de tu solicitud";
            case "reservation","reserva" -> "Actualización de reserva";
            case "restaurant","restaurante" -> "Actualización del establecimiento";
            case "post" -> "Nueva actividad en publicaciones";
            default -> "Nueva actividad en SavorSync";
        };
        var delivery=provider.send(new SecurityEmailEvent(address,subject,
            "Abre SavorSync e inicia sesión para consultar tu bandeja de notificaciones. Puedes cambiar las preferencias en Configuración."));
        return switch(delivery){
            case ACCEPTED -> DeliveryEvents.Result.ACCEPTED;
            case RATE_LIMITED -> DeliveryEvents.Result.RETRYABLE;
            case INVALID_CONFIGURATION,REJECTED -> DeliveryEvents.Result.REJECTED;
            case UNAVAILABLE -> throw new IllegalStateException("Entrega no confirmada");
        };
    }
}
