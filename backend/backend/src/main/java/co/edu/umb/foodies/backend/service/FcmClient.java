package co.edu.umb.foodies.backend.service;

import io.jsonwebtoken.Jwts;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Component;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.KeyFactory;
import java.security.PrivateKey;
import java.security.spec.PKCS8EncodedKeySpec;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Base64;
import java.util.Date;
import java.util.LinkedHashMap;
import java.util.Map;

/** FCM HTTP v1 sin SDK. Nunca registra la cuenta de servicio, los tokens ni la respuesta del proveedor. */
@Component
@Profile("!test")
public class FcmClient {
    private static final Logger LOG = LoggerFactory.getLogger(FcmClient.class);
    private static final String SCOPE = "https://www.googleapis.com/auth/firebase.messaging";
    private static final Duration RENEW_BEFORE = Duration.ofMinutes(5);

    private record Account(String project, String email, PrivateKey key) {}
    private record Access(String token, Instant expires) {}

    private final ObjectMapper json;
    private final Account account;
    private final URI oauth;
    private final URI fcm;
    private final Duration timeout;
    private final Clock clock;
    private final HttpClient client;
    private Access access;

    @Autowired
    public FcmClient(ObjectMapper json, @Value("${FIREBASE_CREDENTIALS_FILE:}") String file) {
        this(json, file, URI.create("https://oauth2.googleapis.com/token"),
                URI.create("https://fcm.googleapis.com"), Duration.ofSeconds(8), Clock.systemUTC());
    }

    FcmClient(ObjectMapper json, String file, URI oauth, URI fcm, Duration timeout, Clock clock) {
        this.json = json;
        this.oauth = oauth;
        this.fcm = fcm;
        this.timeout = timeout;
        this.clock = clock;
        this.client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(3))
                .followRedirects(HttpClient.Redirect.NEVER).build();
        this.account = read(file);
    }

    public boolean ready() {
        return account != null;
    }

    private Account read(String file) {
        if (file == null || file.isBlank()) return null;
        try {
            JsonNode root = json.readTree(Files.readString(Path.of(file.trim())));
            String project = root.path("project_id").asString("");
            String email = root.path("client_email").asString("");
            String pem = root.path("private_key").asString("")
                    .replaceAll("-----(BEGIN|END) PRIVATE KEY-----", "").replaceAll("\\s", "");
            if (!project.matches("[a-z0-9-]{4,64}") || email.isBlank() || pem.isBlank())
                throw new IllegalArgumentException();
            return new Account(project, email, KeyFactory.getInstance("RSA")
                    .generatePrivate(new PKCS8EncodedKeySpec(Base64.getDecoder().decode(pem))));
        } catch (Exception invalid) {
            // Sin mensaje ni causa: podrían contener datos de la credencial.
            LOG.warn("La cuenta de servicio de Firebase no es válida. El servidor sigue sin push.");
            return null;
        }
    }

    /** Una excepción significa que no se sabe si FCM aceptó el aviso: no se debe repetir. */
    public DeliveryEvents.Result send(String device, String title, String body, Map<String, String> data) {
        String bearer;
        try {
            bearer = bearer();
        } catch (IOException unavailable) {
            // Todavía no se envió nada, así que repetir no duplica.
            return DeliveryEvents.Result.RETRYABLE;
        }
        if (bearer == null) return DeliveryEvents.Result.REJECTED;

        var message = new LinkedHashMap<String, Object>();
        message.put("token", device);
        message.put("notification", Map.of("title", title, "body", body));
        if (!data.isEmpty()) message.put("data", data);
        message.put("android", Map.of("priority", "HIGH", "ttl", "86400s",
                "notification", Map.of("channel_id", "savorsync_avisos")));
        var request = HttpRequest.newBuilder(fcm.resolve("/v1/projects/" + account.project() + "/messages:send"))
                .timeout(timeout).header("Authorization", "Bearer " + bearer)
                .header("Content-Type", "application/json; charset=UTF-8")
                .POST(HttpRequest.BodyPublishers.ofString(json.writeValueAsString(Map.of("message", message)))).build();
        HttpResponse<String> response;
        try {
            response = exchange(request);
        } catch (IOException ambiguous) {
            throw new IllegalStateException("Entrega no confirmada");
        }
        int status = response.statusCode();
        if (status == 200) return DeliveryEvents.Result.ACCEPTED;
        if (status == 429 || status == 503) return DeliveryEvents.Result.RETRYABLE;
        if (status == 401) forget(bearer);
        if (status >= 400 && status < 500)
            return unregistered(response.body()) ? DeliveryEvents.Result.INVALID_DEVICE : DeliveryEvents.Result.REJECTED;
        throw new IllegalStateException("Entrega no confirmada");
    }

    private boolean unregistered(String body) {
        try {
            for (JsonNode detail : json.readTree(body).path("error").path("details"))
                if ("UNREGISTERED".equals(detail.path("errorCode").asString(""))) return true;
        } catch (RuntimeException unreadable) {
            // Un cuerpo ilegible no permite dar de baja el equipo.
        }
        return false;
    }

    private synchronized void forget(String token) {
        if (access != null && access.token().equals(token)) access = null;
    }

    /** null si Google rechaza la credencial; IOException si el servicio no está disponible. */
    private synchronized String bearer() throws IOException {
        Instant now = clock.instant();
        if (access != null && now.isBefore(access.expires().minus(RENEW_BEFORE))) return access.token();
        access = null;
        String assertion = Jwts.builder().issuer(account.email()).claim("scope", SCOPE)
                .audience().single("https://oauth2.googleapis.com/token")
                .issuedAt(Date.from(now)).expiration(Date.from(now.plus(Duration.ofHours(1))))
                .signWith(account.key(), Jwts.SIG.RS256).compact();
        String form = "grant_type=" + URLEncoder.encode("urn:ietf:params:oauth:grant-type:jwt-bearer", StandardCharsets.UTF_8)
                + "&assertion=" + assertion;
        var response = exchange(HttpRequest.newBuilder(oauth).timeout(timeout)
                .header("Content-Type", "application/x-www-form-urlencoded")
                .POST(HttpRequest.BodyPublishers.ofString(form)).build());
        int status = response.statusCode();
        if (status == 429 || status >= 500) throw new IOException("OAuth no disponible");
        if (status != 200) {
            LOG.warn("Google rechazó la cuenta de servicio de Firebase.");
            return null;
        }
        try {
            JsonNode body = json.readTree(response.body());
            String token = body.path("access_token").asString("");
            long seconds = body.path("expires_in").asLong(0);
            if (token.isBlank() || seconds <= 0) throw new IOException("Respuesta OAuth inválida");
            access = new Access(token, now.plusSeconds(seconds));
            return token;
        } catch (RuntimeException unreadable) {
            throw new IOException("Respuesta OAuth inválida");
        }
    }

    private HttpResponse<String> exchange(HttpRequest request) throws IOException {
        try {
            return client.send(request, HttpResponse.BodyHandlers.ofString());
        } catch (InterruptedException interrupted) {
            Thread.currentThread().interrupt();
            throw new IOException("Interrumpido");
        }
    }
}
