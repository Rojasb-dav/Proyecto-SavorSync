package co.edu.umb.foodies.backend.service;

import java.security.GeneralSecurityException;
import java.util.Map;
import lombok.RequiredArgsConstructor;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

/** Push Android. Título y texto son genéricos: el detalle se consulta en la bandeja con la sesión abierta. */
@Component
@Profile("!test")
@RequiredArgsConstructor
public class PushTransport implements NoticeOutbox.Transport {
    private final JdbcTemplate db;
    private final PushTokenCipher cipher;
    private final FcmClient fcm;

    private record Device(String installation, byte[] encrypted) {}

    @Override public boolean supports(String channel) {
        return "push".equals(channel) && cipher.ready() && fcm.ready();
    }

    @Override public DeliveryEvents.Result send(NoticeOutbox.Envelope item) {
        if (!supports(item.channel()) || item.staff() || item.device() == null) return DeliveryEvents.Result.REJECTED;
        var devices = db.query("SELECT instalacion,cifrado FROM dispositivos_push WHERE id=? AND cliente_id=? AND baja IS NULL",
                (row, n) -> new Device(row.getString(1), row.getBytes(2)), item.device(), item.account());
        if (devices.size() != 1) return DeliveryEvents.Result.REJECTED;
        String token;
        try {
            token = cipher.decrypt(devices.get(0).encrypted(), item.account(), devices.get(0).installation());
        } catch (GeneralSecurityException unreadable) {
            // La clave cambió. El teléfono vuelve a registrarse al abrir la app.
            return DeliveryEvents.Result.REJECTED;
        }
        return fcm.send(token, NoticeEmailTransport.subject(item.resource()), "Abre SavorSync para ver el detalle.",
                item.resource() == null || item.resourceId() == null ? Map.of()
                        : Map.of("recurso", item.resource(), "recurso_id", item.resourceId()));
    }
}
