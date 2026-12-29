package co.edu.umb.foodies.backend.service;

import com.sun.net.httpserver.HttpServer;
import io.jsonwebtoken.Jwts;
import java.net.InetSocketAddress;
import java.net.URI;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.time.*;
import java.util.*;
import java.util.concurrent.CopyOnWriteArrayList;
import org.junit.jupiter.api.*;
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.api.io.TempDir;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.boot.test.context.runner.ApplicationContextRunner;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.jdbc.core.JdbcTemplate;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

import static co.edu.umb.foodies.backend.service.DeliveryEvents.Result;
import static org.assertj.core.api.Assertions.*;
import static org.mockito.Mockito.mock;

/** Google simulado en 127.0.0.1. Ninguna prueba sale a la red ni usa la cuenta real. */
@ExtendWith(OutputCaptureExtension.class)
class FcmClientTest {
    private static final ObjectMapper JSON = new ObjectMapper();
    private static KeyPair keys;
    @TempDir Path folder;
    private HttpServer google;
    private final List<String> oauthForms = new CopyOnWriteArrayList<>();
    private final List<String> bearers = new CopyOnWriteArrayList<>();
    private final List<String> messages = new CopyOnWriteArrayList<>();
    private volatile int oauthStatus = 200, fcmStatus = 200;
    private volatile String fcmBody = "{}";
    private volatile long delay;
    private Instant now = Instant.now();

    @BeforeAll static void key() throws Exception {
        var generator = KeyPairGenerator.getInstance("RSA");
        generator.initialize(2048);
        keys = generator.generateKeyPair();
    }

    @BeforeEach void start() throws Exception {
        google = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        google.createContext("/token", exchange -> {
            try (exchange) {
                oauthForms.add(new String(exchange.getRequestBody().readAllBytes(), StandardCharsets.UTF_8));
                byte[] body = ("{\"access_token\":\"acceso-" + oauthForms.size() + "\",\"expires_in\":3600}").getBytes(StandardCharsets.UTF_8);
                exchange.sendResponseHeaders(oauthStatus, body.length);
                exchange.getResponseBody().write(body);
            }
        });
        google.createContext("/v1/projects/proyecto-prueba/messages:send", exchange -> {
            try (exchange) {
                bearers.add(exchange.getRequestHeaders().getFirst("Authorization"));
                messages.add(new String(exchange.getRequestBody().readAllBytes(), StandardCharsets.UTF_8));
                if (delay > 0) Thread.sleep(delay);
                byte[] body = fcmBody.getBytes(StandardCharsets.UTF_8);
                exchange.sendResponseHeaders(fcmStatus, body.length);
                exchange.getResponseBody().write(body);
            } catch (InterruptedException stopped) {
                Thread.currentThread().interrupt();
            }
        });
        google.start();
    }

    @AfterEach void stop() { google.stop(0); }

    @ParameterizedTest
    @CsvSource({"200,,ACCEPTED", "404,UNREGISTERED,INVALID_DEVICE", "404,,REJECTED", "400,INVALID_ARGUMENT,REJECTED",
            "401,,REJECTED", "403,SENDER_ID_MISMATCH,REJECTED", "429,QUOTA_EXCEEDED,RETRYABLE", "503,UNAVAILABLE,RETRYABLE"})
    void classifiesEveryAnswer(int status, String code, Result expected) throws Exception {
        fcmStatus = status;
        fcmBody = code == null ? "no es json" : "{\"error\":{\"details\":[{\"errorCode\":\"" + code + "\"}]}}";
        assertThat(send(client(Duration.ofSeconds(5)))).isEqualTo(expected);
        assertThat(messages).hasSize(1);
    }

    @Test void sendsOnlyGenericContentWithHighPriorityAndTheChannel() throws Exception {
        send(client(Duration.ofSeconds(5)));
        JsonNode message = JSON.readTree(messages.get(0)).path("message");
        assertThat(message.path("token").asString("")).isEqualTo("equipo-sintetico");
        assertThat(message.path("notification").path("title").asString("")).isEqualTo("Título");
        assertThat(message.path("data").path("recurso_id").asString("")).isEqualTo("r1");
        assertThat(message.path("android").path("priority").asString("")).isEqualTo("HIGH");
        assertThat(message.path("android").path("notification").path("channel_id").asString("")).isEqualTo("savorsync_avisos");
    }

    @Test void signsTheRequestAndReusesTheTokenUntilItIsAboutToExpire() throws Exception {
        var client = client(Duration.ofSeconds(5));
        send(client);
        now = now.plus(Duration.ofMinutes(54));
        send(client);
        assertThat(oauthForms).hasSize(1);
        now = now.plus(Duration.ofMinutes(2));
        send(client);
        assertThat(bearers).containsExactly("Bearer acceso-1", "Bearer acceso-1", "Bearer acceso-2");

        String form = URLDecoder.decode(oauthForms.get(0), StandardCharsets.UTF_8);
        assertThat(form).startsWith("grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer&assertion=");
        String jwt = form.substring(form.indexOf("assertion=") + 10);
        var claims = Jwts.parser().verifyWith(keys.getPublic()).build().parseSignedClaims(jwt);
        assertThat(claims.getHeader().getAlgorithm()).isEqualTo("RS256");
        assertThat(claims.getPayload().getIssuer()).isEqualTo("servidor@example.test");
        assertThat(claims.getPayload().get("scope")).isEqualTo("https://www.googleapis.com/auth/firebase.messaging");
        assertThat(new String(Base64.getUrlDecoder().decode(jwt.split("\\.")[1]), StandardCharsets.UTF_8))
                .contains("\"aud\":\"https://oauth2.googleapis.com/token\"");
    }

    @Test void aRejectedAccessTokenIsNotReused() throws Exception {
        var client = client(Duration.ofSeconds(5));
        fcmStatus = 401;
        assertThat(send(client)).isEqualTo(Result.REJECTED);
        fcmStatus = 200;
        assertThat(send(client)).isEqualTo(Result.ACCEPTED);
        assertThat(oauthForms).hasSize(2);
    }

    @ParameterizedTest
    @CsvSource({"503,RETRYABLE", "429,RETRYABLE", "400,REJECTED"})
    void withoutAnAccessTokenNothingIsSent(int status, Result expected) throws Exception {
        oauthStatus = status;
        assertThat(send(client(Duration.ofSeconds(5)))).isEqualTo(expected);
        assertThat(messages).isEmpty();
    }

    @Test void anUnclearAnswerIsNeverRetried() throws Exception {
        var client = client(Duration.ofMillis(700));
        fcmStatus = 500;
        assertThatThrownBy(() -> send(client)).isInstanceOf(IllegalStateException.class);
        fcmStatus = 200;
        delay = 1500;
        assertThatThrownBy(() -> send(client)).isInstanceOf(IllegalStateException.class)
                .hasMessage("Entrega no confirmada").hasNoCause();
    }

    @ParameterizedTest
    @ValueSource(strings = {"", "no-existe.json", "vacia.json", "clave-mala.json"})
    void theServerStartsWithoutPushWhenTheAccountIsMissingOrInvalid(String file, CapturedOutput output) throws Exception {
        Files.writeString(folder.resolve("vacia.json"), "{}");
        Files.writeString(folder.resolve("clave-mala.json"),
                "{\"project_id\":\"proyecto-prueba\",\"client_email\":\"servidor@example.test\",\"private_key\":\"secreto-ilegible\"}");
        var runner = new ApplicationContextRunner().withBean(JdbcTemplate.class, () -> mock(JdbcTemplate.class))
                .withBean(ObjectMapper.class, ObjectMapper::new)
                .withUserConfiguration(PushTokenCipher.class, FcmClient.class, PushTransport.class)
                .withPropertyValues("app.push.key=" + Base64.getEncoder().encodeToString(new byte[32]),
                        "FIREBASE_CREDENTIALS_FILE=" + (file.isEmpty() ? "" : folder.resolve(file).toString().replace('\\', '/')));
        runner.run(context -> {
            assertThat(context).hasNotFailed();
            assertThat(context.getBean(PushTransport.class).supports("push")).isFalse();
        });
        assertThat(output.getAll()).doesNotContain("secreto-ilegible", "servidor@example.test");
    }

    @Test void pushNeedsBothTheAccountAndTheKeyAndStaysOutOfTests() throws Exception {
        String account = account().toString().replace('\\', '/');
        var runner = new ApplicationContextRunner().withBean(JdbcTemplate.class, () -> mock(JdbcTemplate.class))
                .withBean(ObjectMapper.class, ObjectMapper::new)
                .withUserConfiguration(PushTokenCipher.class, FcmClient.class, PushTransport.class)
                .withPropertyValues("FIREBASE_CREDENTIALS_FILE=" + account);
        runner.run(context -> assertThat(context.getBean(PushTransport.class).supports("push")).isFalse());
        runner.withPropertyValues("app.push.key=" + Base64.getEncoder().encodeToString(new byte[32])).run(context -> {
            assertThat(context.getBean(PushTransport.class).supports("push")).isTrue();
            assertThat(context.getBean(PushTransport.class).supports("email")).isFalse();
        });
        runner.withPropertyValues("spring.profiles.active=test")
                .run(context -> assertThat(context.getBeanNamesForType(PushTransport.class)).isEmpty());
    }

    private Result send(FcmClient client) {
        return client.send("equipo-sintetico", "Título", "Texto", Map.of("recurso", "post", "recurso_id", "r1"));
    }

    private Path account() throws Exception {
        String pem = "-----BEGIN PRIVATE KEY-----\n" + Base64.getMimeEncoder(64, new byte[]{'\n'})
                .encodeToString(keys.getPrivate().getEncoded()) + "\n-----END PRIVATE KEY-----\n";
        return Files.writeString(folder.resolve("cuenta.json"), JSON.writeValueAsString(Map.of(
                "project_id", "proyecto-prueba", "client_email", "servidor@example.test", "private_key", pem)));
    }

    private FcmClient client(Duration timeout) throws Exception {
        URI base = URI.create("http://127.0.0.1:" + google.getAddress().getPort());
        var clock = new Clock() {
            @Override public ZoneId getZone() { return ZoneOffset.UTC; }
            @Override public Clock withZone(ZoneId zone) { return this; }
            @Override public Instant instant() { return now; }
        };
        return new FcmClient(JSON, account().toString(), base.resolve("/token"), base, timeout, clock);
    }
}
