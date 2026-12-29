package co.edu.umb.foodies.backend.service;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;
import lombok.RequiredArgsConstructor;

/** On unless APP_NOTICES_EMAIL=false. Each account decides per type in its preferences. Security codes are dispatched separately, never through the outbox. */
@Component
@Profile("!test")
@ConditionalOnProperty(name="app.notices.email",havingValue="true",matchIfMissing=true)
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
        return dispatch(recipients.get(0),item.resource(),detail(item),brevo);
    }

    /** Datos propios del destinatario; el radicado y el estado se leen al enviar. */
    private String detail(NoticeOutbox.Envelope item){
        String sql=switch(java.util.Objects.toString(item.resource(),"")){
            case "pqrs" -> "SELECT id a,estado b,'' c FROM pqrs WHERE id=?"+(item.staff()?"":" AND cliente_id=?");
            case "reservation" -> """
                SELECT t.nombre a,r.estado b,CONCAT(DATE_FORMAT(r.fecha_reserva,'%d/%m/%Y, '),TIME_FORMAT(r.hora_reserva,'%l:%i '),IF(HOUR(r.hora_reserva)<12,'a. m.','p. m.')) c
                FROM reservas r JOIN restaurantes t ON t.id=r.restaurante_id WHERE r.id=? AND ? IN (r.cliente_id,t.owner_id)
                """;
            default -> null;
        };
        if(sql==null)return "";
        Object[] keys=item.staff()?new Object[]{item.resourceId()}:new Object[]{item.resourceId(),item.account()};
        return db.query(sql,(row,n)->"pqrs".equals(item.resource())
            ?caseText(row.getString("a"),row.getString("b"))
            :bookingText(row.getString("a"),row.getString("c"),row.getString("b")),keys).stream().findFirst().orElse("");
    }

    static String caseText(String id,String state){
        return "Radicado: "+id+"\nEstado: "+state.replace('_',' ')+"\n\n";
    }
    static String bookingText(String venue,String when,String state){
        return "Reserva en "+venue+" para el "+when+"\nEstado: "+state+"\n\n";
    }

    static String subject(String resource){
        return switch(java.util.Objects.toString(resource,"")){
            case "pqrs" -> "Actualización de tu solicitud";
            case "reservation" -> "Actualización de reserva";
            case "restaurant" -> "Actualización del establecimiento";
            case "approval" -> "Tu establecimiento está activo";
            case "post" -> "Nueva actividad en publicaciones";
            case "review_reply" -> "Un restaurante respondió tu reseña";
            case "moderation" -> "Aviso de moderación";
            case "team" -> "Novedad de equipo e invitaciones";
            case "report" -> "Contenido pendiente de revisión";
            default -> "Nueva actividad en SavorSync";
        };
    }

    static DeliveryEvents.Result dispatch(String address,String resource,String detail,SecurityEmailProvider provider){
        var delivery=provider.send(new SecurityEmailEvent(address,subject(resource),detail+
            "Abre SavorSync e inicia sesión para consultar tu bandeja de notificaciones. Puedes cambiar las preferencias en Configuración."));
        return switch(delivery){
            case ACCEPTED -> DeliveryEvents.Result.ACCEPTED;
            case RATE_LIMITED -> DeliveryEvents.Result.RETRYABLE;
            case INVALID_CONFIGURATION,REJECTED -> DeliveryEvents.Result.REJECTED;
            case UNAVAILABLE -> throw new IllegalStateException("Entrega no confirmada");
        };
    }
}
