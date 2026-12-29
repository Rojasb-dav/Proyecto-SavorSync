package co.edu.umb.foodies.backend;

import co.edu.umb.foodies.backend.dto.CommentDTO;
import co.edu.umb.foodies.backend.dto.PostDTO;
import co.edu.umb.foodies.backend.dto.ReservationDTO;
import jakarta.persistence.EntityManagerFactory;
import org.springframework.core.env.Environment;
import co.edu.umb.foodies.backend.dto.response.AuthResponse;
import co.edu.umb.foodies.backend.dto.response.RegistrationResponse;
import co.edu.umb.foodies.backend.dto.response.UserResponse;
import co.edu.umb.foodies.backend.model.Employee;
import co.edu.umb.foodies.backend.model.PasswordResetToken;
import co.edu.umb.foodies.backend.model.User;
import co.edu.umb.foodies.backend.repository.ClientSessionRepository;
import co.edu.umb.foodies.backend.repository.EmployeeRepository;
import co.edu.umb.foodies.backend.repository.EmployeeSessionRepository;
import co.edu.umb.foodies.backend.repository.PostRepository;
import co.edu.umb.foodies.backend.repository.UserRepository;
import co.edu.umb.foodies.backend.service.AccountIdentityRegistry;
import co.edu.umb.foodies.backend.service.AuthService;
import co.edu.umb.foodies.backend.service.CloudinaryAssetRegistry;
import co.edu.umb.foodies.backend.service.CloudinaryService;
import co.edu.umb.foodies.backend.service.PostService;
import co.edu.umb.foodies.backend.service.UserService;
import org.hibernate.resource.jdbc.spi.StatementInspector;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.mockito.ArgumentCaptor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.context.bean.override.mockito.MockitoSpyBean;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.resttestclient.TestRestTemplate;
import org.springframework.boot.resttestclient.autoconfigure.AutoConfigureTestRestTemplate;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@AutoConfigureTestRestTemplate
@ActiveProfiles("test")
@EnabledIfEnvironmentVariable(named = "SAVORSYNC_SESSION_MYSQL_URL",
        matches = "jdbc:mysql://127\\.0\\.0\\.1:[0-9]+/foodies_db(?:_v(?:32|34)_[a-z0-9_]+)?(?:\\?.*)?")
class SessionMySqlTest {

    static {
        // Como en main(): la clase principal fija UTC antes de abrir la primera conexión.
        try {
            Class.forName(BackendApplication.class.getName());
        } catch (ClassNotFoundException impossible) {
            throw new ExceptionInInitializerError(impossible);
        }
    }

    private static final String JWT_SECRET = UUID.randomUUID().toString() + UUID.randomUUID();

    @Autowired private TestRestTemplate http;
    @Autowired private jakarta.servlet.ServletContext servletContext;
    @Autowired private EntityManagerFactory entityManagerFactory;
    @Autowired private Environment environment;
    @Autowired private org.springframework.transaction.support.TransactionTemplate transaction;
    @Autowired private JdbcTemplate jdbc;
    @Autowired private UserService userService;
    @Autowired private AuthService authService;
    @Autowired private PostService postService;
    @Autowired private CloudinaryAssetRegistry assetRegistry;
    @Autowired private AccountIdentityRegistry identities;
    @Autowired private co.edu.umb.foodies.backend.service.PushTokenCipher pushCipher;
    @Autowired private UserRepository users;
    @Autowired private EmployeeRepository employees;
    @Autowired private ClientSessionRepository clientSessions;
    @Autowired private EmployeeSessionRepository employeeSessions;
    @Autowired private PasswordEncoder passwordEncoder;

    @MockitoSpyBean private PostRepository postRepository;
    @MockitoSpyBean private co.edu.umb.foodies.backend.repository.NotificationRepository notifications;
    @MockitoBean private JavaMailSender mailSender;
    @MockitoBean private CloudinaryService cloudinary;
    @MockitoBean private co.edu.umb.foodies.backend.service.DeliveryEvents.Channel synthetic;
    @Autowired private co.edu.umb.foodies.backend.service.DeliveryEvents delivery;

    @Test
    void businessChannelsObserveCommitConsentRetryAndInvalidation(){
        var kind=co.edu.umb.foodies.backend.service.DeliveryEvents.Kind.TICKET;
        var seen=new java.util.ArrayList<UUID>();
        org.mockito.Mockito.when(synthetic.allowed(org.mockito.ArgumentMatchers.any())).thenReturn(true);
        org.mockito.Mockito.when(synthetic.deliver(org.mockito.ArgumentMatchers.any())).thenAnswer(invocation->{
            co.edu.umb.foodies.backend.service.DeliveryEvents.Notice n=invocation.getArgument(0);
            seen.add(n.key());
            return seen.size()==1 ? co.edu.umb.foodies.backend.service.DeliveryEvents.Result.RETRYABLE :
                    co.edu.umb.foodies.backend.service.DeliveryEvents.Result.INVALID_DEVICE;
        });
        transaction.executeWithoutResult(tx->{delivery.queue(kind,"synthetic","rollback"); tx.setRollbackOnly();});
        assertThat(seen).isEmpty();
        transaction.executeWithoutResult(tx->{delivery.queue(kind,"synthetic","commit");assertThat(seen).isEmpty();});
        assertThat(seen).hasSize(2);
        assertThat(seen.get(0)).isEqualTo(seen.get(1));
        org.mockito.Mockito.verify(synthetic).invalidate(org.mockito.ArgumentMatchers.any());
        org.mockito.Mockito.when(synthetic.allowed(org.mockito.ArgumentMatchers.any())).thenReturn(false);
        transaction.executeWithoutResult(tx->delivery.queue(kind,"synthetic","muted"));
        assertThat(seen).hasSize(2);
    }

    @DynamicPropertySource
    static void properties(DynamicPropertyRegistry properties) {
        properties.add("spring.datasource.url", () -> System.getenv("SAVORSYNC_SESSION_MYSQL_URL"));
        properties.add("spring.datasource.username", () -> System.getenv("SAVORSYNC_SESSION_MYSQL_USER"));
        properties.add("spring.datasource.password", () -> System.getenv("SAVORSYNC_SESSION_MYSQL_PASSWORD"));
        properties.add("app.jwt.secret", () -> JWT_SECRET);
        properties.add("app.push.key", () -> java.util.Base64.getEncoder().encodeToString(
            JWT_SECRET.substring(0,32).getBytes(java.nio.charset.StandardCharsets.UTF_8)));
        properties.add("app.flyway.enabled", () -> "true");
        properties.add("spring.jpa.hibernate.ddl-auto", () -> "validate");
        properties.add("spring.jpa.properties.hibernate.session_factory.statement_inspector",
                () -> AccountLockObserver.class.getName());
        properties.add("app.security.codes.max-per-hour", () -> "100000");
        properties.add("app.security.codes.source-max-per-hour", () -> "100000");
        properties.add("app.security.codes.resend-seconds", () -> "0");
        properties.add("cloudinary.cloud-name", () -> "local-test");
        properties.add("cloudinary.api-key", () -> "local-test");
        properties.add("cloudinary.api-secret", () -> "local-test");
        properties.add("spring.mail.username", () -> "local-test@example.test");
        properties.add("spring.mail.password", () -> "local-test");
    }

    @Test
    void loginReadsTheCommittedPasswordAfterConcurrentReset() throws Exception {
        RegisteredUser account = registerAndVerify("resetlock", "foodie");
        assertThat(http.postForEntity("/api/v1/auth/forgot-password", Map.of("email", account.email()),
                Void.class).getStatusCode()).isEqualTo(HttpStatus.ACCEPTED);
        String code = extractCode(lastMail()).code();
        String replacement = UUID.randomUUID().toString();
        var loginRequest = new co.edu.umb.foodies.backend.dto.request.LoginRequest();
        loginRequest.setEmail(account.email());
        loginRequest.setPassword("V32-safe-test-password");
        var lockingRead = new CountDownLatch(1);
        var worker = Executors.newSingleThreadExecutor();

        try {
            var login = transaction.execute(ignored -> {
                assertThat(authService.resetPassword(account.email(), code, replacement)).isTrue();
                var result = worker.submit(() -> {
                    AccountLockObserver.beforeAccountLock.set(lockingRead::countDown);
                    try {
                        authService.login(loginRequest, null);
                        return HttpStatus.OK;
                    } catch (org.springframework.web.server.ResponseStatusException rejected) {
                        return rejected.getStatusCode();
                    } finally {
                        AccountLockObserver.beforeAccountLock.remove();
                    }
                });
                awaitLockingRead(lockingRead);
                return result;
            });

            assertThat(login.get(15, TimeUnit.SECONDS)).isEqualTo(HttpStatus.UNAUTHORIZED);
            assertThat(currentUser(account.token()).getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
            assertThat(count("SELECT COUNT(*) FROM sesiones_cliente WHERE cliente_id=? AND activa",
                    account.userId())).isZero();

            var fresh = http.postForEntity("/api/v1/auth/login",
                    Map.of("email", account.email(), "password", replacement), AuthResponse.class);
            assertThat(fresh.getStatusCode()).isEqualTo(HttpStatus.OK);
            assertThat(currentUser(fresh.getBody().getToken()).getStatusCode()).isEqualTo(HttpStatus.OK);
        } finally {
            worker.shutdownNow();
        }
    }

    private static void awaitLockingRead(CountDownLatch lockingRead) {
        try {
            assertThat(lockingRead.await(15, TimeUnit.SECONDS))
                    .as("login reaches the locking SQL while reset is still uncommitted").isTrue();
        } catch (InterruptedException interrupted) {
            Thread.currentThread().interrupt();
            throw new AssertionError("Interrupted while verifying login synchronization", interrupted);
        }
    }

    public static final class AccountLockObserver implements StatementInspector {
        private static final ThreadLocal<Runnable> beforeAccountLock = new ThreadLocal<>();

        @Override
        public String inspect(String sql) {
            String normalized = sql.toLowerCase(Locale.ROOT);
            Runnable callback = beforeAccountLock.get();
            if (callback != null && normalized.contains("clientes") && normalized.contains("for update")) {
                callback.run();
            }
            return sql;
        }
    }

    @Test
    void registersWithoutJwtThenVerifiesLogsOutAndRevokesSessions() {
        String username = unique("foodie");
        String email = username + "@example.test";
        String password = "V32-safe-test-password";
        assertThat(currentUser(null).getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);

        ResponseEntity<RegistrationResponse> registration = register(email, username, password, "foodie");
        assertThat(registration.getStatusCode()).isEqualTo(HttpStatus.ACCEPTED);
        RegistrationResponse pending = registration.getBody();
        assertThat(pending).isNotNull();
        assertThat(pending.verificationRequired()).isTrue();
        assertThat(pending.challengeId()).isNotBlank();
        assertThat(pending.requestedRole()).isEqualTo("foodie");
        assertThat(jdbc.queryForObject(
                "select count(*) from sesiones_cliente s join clientes c on c.id = s.cliente_id where c.email = ?",
                Integer.class, email)).isZero();

        SimpleMailMessage sent = lastMail();
        assertThat(sent.getTo()).containsExactly(email);
        VerificationCode emailed = extractCode(sent);
        assertThat(emailed.challengeId()).isEqualTo(pending.challengeId());

        AuthResponse first = verify(pending.challengeId(), emailed.code());
        assertSessionPersisted(first);
        String userId = first.getUser().getId();

        String postId = UUID.randomUUID().toString();
        jdbc.update("insert into publicaciones (id, cliente_id, contenido, es_publica, estado) values (?, ?, ?, true, 'publicada')",
                postId, userId, "Reseña de prueba MySQL");
        assertThat(currentUser(first.getToken()).getStatusCode()).isEqualTo(HttpStatus.OK);

        String commentsPath = "/api/v1/posts/" + postId + "/comments";
        assertThat(http.getForEntity(commentsPath, String.class).getStatusCode()).isEqualTo(HttpStatus.OK);
        jdbc.update("update publicaciones set es_publica = false where id = ?", postId);
        assertThat(http.getForEntity(commentsPath, String.class).getStatusCode()).isEqualTo(HttpStatus.NOT_FOUND);
        assertThat(http.exchange(commentsPath, HttpMethod.GET,
                new HttpEntity<>(headers(first.getToken())), String.class).getStatusCode()).isEqualTo(HttpStatus.OK);

        ResponseEntity<AuthResponse> login = http.postForEntity("/api/v1/auth/login",
                Map.of("email", email, "password", password), AuthResponse.class);
        assertThat(login.getStatusCode()).isEqualTo(HttpStatus.OK);
        AuthResponse second = login.getBody();
        assertThat(second).isNotNull();
        assertThat(second.getToken()).isNotEqualTo(first.getToken());

        ResponseEntity<String> logout = http.exchange("/api/v1/auth/logout", HttpMethod.POST,
                new HttpEntity<>(headers(first.getToken())), String.class);
        assertThat(logout.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(currentUser(first.getToken()).getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
        assertThat(currentUser(second.getToken()).getStatusCode()).isEqualTo(HttpStatus.OK);

        userService.toggleUserStatus(userId);
        assertThat(currentUser(second.getToken()).getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
        userService.toggleUserStatus(userId);
        assertThat(currentUser(second.getToken()).getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
        assertThat(jdbc.queryForObject(
                "select count(*) from sesiones_cliente where cliente_id = ? and activa = true",
                Integer.class, userId)).isZero();
    }

    @Test
    void preservesRequestedRestaurantRoleAcrossResendAndRevokesSessionOnApproval() {
        String username = unique("restapp");
        String email = username + "@example.test";
        String password = "V32-safe-test-password";
        ResponseEntity<RegistrationResponse> registrationResponse =
                register(email, username, password, "restaurant_admin");
        assertThat(registrationResponse.getStatusCode())
                .as("registration HTTP response: %s", registrationResponse.getBody())
                .isEqualTo(HttpStatus.ACCEPTED);
        RegistrationResponse registration = registrationResponse.getBody();
        assertThat(registration).isNotNull();
        assertThat(registration.verificationRequired())
                .as("registration response: %s", registration)
                .isTrue();
        assertThat(registration.requestedRole()).isEqualTo("restaurant_admin");

        ResponseEntity<RegistrationResponse> resendResponse = http.postForEntity(
                "/api/v1/auth/email/verification",
                Map.of("email", email, "challengeId", registration.challengeId()),
                RegistrationResponse.class);
        assertThat(resendResponse.getStatusCode()).isEqualTo(HttpStatus.ACCEPTED);
        RegistrationResponse resent = resendResponse.getBody();
        assertThat(resent).isNotNull();
        assertThat(resent.requestedRole()).isEqualTo("restaurant_admin");
        AuthResponse applicantSession = verify(resent.challengeId(), extractCode(lastMail()).code());
        assertThat(applicantSession.getUser().getRole()).isEqualTo("foodie");
        assertThat(identities.requestedRole("client", applicantSession.getUser().getId()))
                .isEqualTo("restaurant_admin");

        ResponseEntity<co.edu.umb.foodies.backend.model.Pqrs> request = http.exchange(
                "/api/v1/auth/restaurant-admin/request", HttpMethod.POST,
                new HttpEntity<>(Map.of("description", "Solicitud sintética de prueba"),
                        headers(applicantSession.getToken())),
                co.edu.umb.foodies.backend.model.Pqrs.class);
        assertThat(request.getStatusCode()).isEqualTo(HttpStatus.ACCEPTED);
        assertThat(request.getBody()).isNotNull();

        Employee systemAdmin = createEmployee("admin_sistema", false);
        ResponseEntity<AuthResponse> beforeVerify = http.postForEntity("/api/v1/auth/login",
                Map.of("email", systemAdmin.getEmail(), "password", "V32-safe-test-password"),
                AuthResponse.class);
        assertThat(beforeVerify.getStatusCode()).isEqualTo(HttpStatus.FORBIDDEN);

        RegistrationResponse adminChallenge = http.postForEntity("/api/v1/auth/email/verification",
                Map.of("email", systemAdmin.getEmail(), "password", password), RegistrationResponse.class).getBody();
        assertThat(adminChallenge).isNotNull();
        assertThat(adminChallenge.requestedRole()).isEqualTo("employee");
        AuthResponse adminSession = verify(adminChallenge.challengeId(), extractCode(lastMail()).code());
        assertThat(adminSession.getUser().getRole()).isEqualTo("admin_sistema");

        String moderatorUsername = unique("moderator");
        ResponseEntity<UserResponse> moderator = http.exchange("/api/v1/auth/moderators", HttpMethod.POST,
                new HttpEntity<>(Map.of(
                        "email", moderatorUsername + "@example.test",
                        "username", moderatorUsername,
                        "password", "V32-safe-test-password",
                        "fullName", "Moderador de pruebas"),
                        headers(adminSession.getToken())),
                UserResponse.class);
        assertThat(moderator.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        assertThat(moderator.getBody()).isNotNull();
        assertThat(moderator.getBody().getRole()).isEqualTo("moderador");
        assertThat(currentUser(adminSession.getToken()).getStatusCode()).isEqualTo(HttpStatus.OK);

        ResponseEntity<UserResponse> approval = http.exchange(
                "/api/v1/auth/restaurant-admin/requests/" + request.getBody().getId() + "/approve",
                HttpMethod.POST, new HttpEntity<>(headers(adminSession.getToken())), UserResponse.class);
        assertThat(approval.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(approval.getBody()).isNotNull();
        assertThat(approval.getBody().getRole()).isEqualTo("restaurant_admin");
        assertThat(currentUser(applicantSession.getToken()).getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
        assertThat(currentUser(adminSession.getToken()).getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(jdbc.queryForObject(
                "select count(*) from sesiones_cliente where cliente_id = ? and activa = true",
                Integer.class, applicantSession.getUser().getId())).isZero();

        String attended = "SELECT estado,respuesta,fecha_gestion,fecha_cierre FROM pqrs WHERE id=?";
        Map<String, Object> stored = jdbc.queryForMap(attended, request.getBody().getId());
        assertThat(stored.get("estado")).isEqualTo("resuelta");
        assertThat((String) stored.get("respuesta")).startsWith("Solicitud aprobada");
        assertThat(stored.get("fecha_gestion")).isNotNull();
        assertThat(stored.get("fecha_cierre")).isNotNull();
        assertThat(http.exchange(
                "/api/v1/auth/restaurant-admin/requests/" + request.getBody().getId() + "/approve",
                HttpMethod.POST, new HttpEntity<>(headers(adminSession.getToken())), Map.class)
                .getStatusCode()).isEqualTo(HttpStatus.CONFLICT);
        assertThat(jdbc.queryForMap(attended, request.getBody().getId())).isEqualTo(stored);

        assertEmployeeCanCompleteVerification("moderador");
    }

    @Test
    void verifyingARestaurantRegistrationFilesOneRequestThatCanBeApproved() {
        String requests = "SELECT COUNT(*) FROM pqrs WHERE cliente_id=?";
        RegisteredUser foodie = registerAndVerify("comensal", "foodie");
        assertThat(count(requests, foodie.userId())).isZero();

        String username = unique("duenio");
        String email = username + "@example.test";
        RegistrationResponse challenge =
                register(email, username, "V32-safe-test-password", "restaurant_admin").getBody();
        String applicant = users.findByEmail(email).orElseThrow().getId();
        assertThat(count(requests, applicant)).isZero();

        // El registro desde el móvil también deja la solicitud y conserva el rol foodie.
        HttpHeaders mobile = new HttpHeaders();
        mobile.set("X-Platform", "mobile");
        Map<String, String> proof = Map.of("challengeId", challenge.challengeId(),
                "code", extractCode(lastMail()).code());
        ResponseEntity<AuthResponse> verified = http.postForEntity("/api/v1/auth/email/verify",
                new HttpEntity<>(proof, mobile), AuthResponse.class);
        assertThat(verified.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(verified.getBody().getUser().getRole()).isEqualTo("foodie");
        assertThat(http.postForEntity("/api/v1/auth/email/verify", proof, Map.class).getStatusCode())
                .isEqualTo(HttpStatus.BAD_REQUEST);

        // El botón de Editar perfil reutiliza la solicitud abierta.
        assertThat(status(HttpMethod.POST, "/api/v1/auth/restaurant-admin/request",
                verified.getBody().getToken(), Map.of("description", "Otra descripción"))).isEqualTo(202);

        Map<String, Object> request = jdbc.queryForMap(
                "SELECT id,tipo,asunto,descripcion,estado FROM pqrs WHERE cliente_id=?", applicant);
        assertThat(request.get("estado")).isEqualTo("recibida");
        assertThat(request.get("tipo")).isEqualTo("peticion");
        assertThat(request.get("asunto")).isEqualTo("Solicitud de administración de restaurante");
        assertThat((String) request.get("descripcion")).startsWith("Solicitud enviada automáticamente");

        String admin = login(createEmployee("admin_sistema", true).getEmail());
        assertThat(status(HttpMethod.POST, "/api/v1/auth/restaurant-admin/requests/" + request.get("id") + "/approve",
                admin, null)).isEqualTo(200);
        assertThat(jdbc.queryForObject("SELECT rol FROM clientes WHERE id=?", String.class, applicant))
                .isEqualTo("restaurant_admin");
        assertThat(jdbc.queryForObject("SELECT estado FROM pqrs WHERE cliente_id=?", String.class, applicant))
                .isEqualTo("resuelta");
        assertThat(count(requests, foodie.userId())).isZero();
    }

    @Test
    void mobileAcceptsOnlyFoodiesAndWebAcceptsEveryRole() {
        String webOnly = "Esta cuenta se usa desde la aplicación web de SavorSync.";
        RegisteredUser owner = registerAndVerify("duenio", "restaurant_admin");
        jdbc.update("UPDATE clientes SET rol='restaurant_admin' WHERE id=?", owner.userId());
        Map<String, String> accounts = Map.of(
                "foodie", registerAndVerify("comensal", "foodie").email(),
                "restaurant_admin", owner.email(),
                "moderador", createEmployee("moderador", true).getEmail(),
                "admin_sistema", createEmployee("admin_sistema", true).getEmail());

        accounts.forEach((role, email) -> {
            int before = sessionsOf(email);
            for (String platform : new String[]{"web", null}) {
                ResponseEntity<Map> accepted = loginFrom(platform, email, "V32-safe-test-password");
                assertThat(accepted.getStatusCode()).as("%s desde %s", role, platform).isEqualTo(HttpStatus.OK);
                assertThat(((Map<?, ?>) accepted.getBody().get("user")).get("role")).isEqualTo(role);
            }
            assertThat(sessionsOf(email)).isEqualTo(before + 2);

            ResponseEntity<Map> mobile = loginFrom("mobile", email, "V32-safe-test-password");
            if (role.equals("foodie")) {
                assertThat(mobile.getStatusCode()).isEqualTo(HttpStatus.OK);
                assertThat(sessionsOf(email)).isEqualTo(before + 3);
            } else {
                assertThat(mobile.getStatusCode()).as(role).isEqualTo(HttpStatus.FORBIDDEN);
                assertThat(mobile.getBody().get("message")).isEqualTo(webOnly);
                assertThat(mobile.getBody()).doesNotContainKey("token");
                assertThat(sessionsOf(email)).isEqualTo(before + 2);
            }

            for (String platform : new String[]{"web", "mobile"}) {
                ResponseEntity<Map> wrong = loginFrom(platform, email, "contrasena-incorrecta");
                assertThat(wrong.getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
                assertThat(wrong.getBody().get("message")).isEqualTo("Credenciales inválidas.");
            }
        });
    }

    @Test
    void mobileVerificationConfirmsTheEmailOfAWebAccountWithoutOpeningASession() {
        String username = unique("duenio");
        String ownerEmail = username + "@example.test";
        register(ownerEmail, username, "V32-safe-test-password", "restaurant_admin");
        jdbc.update("UPDATE clientes SET rol='restaurant_admin' WHERE email=?", ownerEmail);
        assertMobileVerificationOpensNoSession(ownerEmail, "clientes");

        for (String role : List.of("moderador", "admin_sistema")) {
            String email = createEmployee(role, false).getEmail();
            http.postForEntity("/api/v1/auth/email/verification",
                    Map.of("email", email, "password", "V32-safe-test-password"), RegistrationResponse.class);
            assertMobileVerificationOpensNoSession(email, "empleados");
        }
    }

    private void assertMobileVerificationOpensNoSession(String email, String table) {
        // Sin verificar, el móvil ya indica usar la web y no pide el código.
        assertThat(loginFrom("mobile", email, "V32-safe-test-password").getBody().get("message"))
                .isEqualTo("Esta cuenta se usa desde la aplicación web de SavorSync.");
        VerificationCode proof = extractCode(lastMail());
        HttpHeaders mobile = new HttpHeaders();
        mobile.set("X-Platform", "mobile");
        ResponseEntity<Map> response = http.postForEntity("/api/v1/auth/email/verify", new HttpEntity<>(
                Map.of("challengeId", proof.challengeId(), "code", proof.code()), mobile), Map.class);
        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.FORBIDDEN);
        assertThat(response.getBody().get("message"))
                .isEqualTo("Esta cuenta se usa desde la aplicación web de SavorSync.");
        assertThat(count("SELECT COUNT(*) FROM " + table + " WHERE email=? AND email_verified=1", email)).isEqualTo(1);
        assertThat(sessionsOf(email)).isZero();
        assertThat(loginFrom("web", email, "V32-safe-test-password").getStatusCode()).isEqualTo(HttpStatus.OK);
    }

    private ResponseEntity<Map> loginFrom(String platform, String email, String password) {
        HttpHeaders headers = new HttpHeaders();
        if (platform != null) headers.set("X-Platform", platform);
        return http.postForEntity("/api/v1/auth/login",
                new HttpEntity<>(Map.of("email", email, "password", password), headers), Map.class);
    }

    private int sessionsOf(String email) {
        return count("SELECT COUNT(*) FROM sesiones_cliente s JOIN clientes c ON c.id=s.cliente_id WHERE c.email=?", email)
                + count("SELECT COUNT(*) FROM sesiones_empleado s JOIN empleados e ON e.id=s.empleado_id WHERE e.email=?", email);
    }

    @Test
    void emailOnlyResendDoesNotDiscloseTheAccountOrInvalidateItsChallenge() {
        String username = unique("private");
        String email = username + "@example.test";
        RegistrationResponse registration = register(email, username, "V32-safe-test-password",
                "restaurant_admin").getBody();
        assertThat(registration).isNotNull();
        VerificationCode original = extractCode(lastMail());

        for (Map<String, String> unproven : List.of(
                Map.of("email", email),
                Map.of("email", username + ".unknown@example.test"),
                Map.of("email", email, "password", "wrong-test-password"),
                Map.of("email", email, "challengeId", UUID.randomUUID().toString()))) {
            var response = http.postForEntity("/api/v1/auth/email/verification",
                    unproven, RegistrationResponse.class);
            assertThat(response.getStatusCode()).isEqualTo(HttpStatus.ACCEPTED);
            assertThat(response.getBody()).isEqualTo(new RegistrationResponse(true, null, 0, null));
        }
        org.mockito.Mockito.verify(mailSender, times(1)).send(any(SimpleMailMessage.class));
        verify(registration.challengeId(), original.code());
    }

    @Test
    void recordsFailedAttemptAndConsumesAValidCodeOnceAcrossConcurrentRequests() throws Exception {
        String username = unique("once");
        String email = username + "@example.test";
        RegistrationResponse pending = register(email, username, "V32-safe-test-password", "foodie").getBody();
        assertThat(pending).isNotNull();
        String correct = extractCode(lastMail()).code();
        String wrong = "123456".equals(correct) ? "654321" : "123456";
        String path = "/api/v1/auth/email/verify";
        var invalid = http.postForEntity(path,
                Map.of("challengeId", pending.challengeId(), "code", wrong), String.class);
        assertThat(invalid.getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        assertThat(jdbc.queryForObject("select failed_attempts from tokens_recuperacion where id = ?",
                Integer.class, pending.challengeId())).isEqualTo(1);

        var workers = java.util.concurrent.Executors.newFixedThreadPool(2);
        var ready = new java.util.concurrent.CyclicBarrier(2);
        java.util.concurrent.Callable<Integer> verifyConcurrently = () -> {
            ready.await(10, java.util.concurrent.TimeUnit.SECONDS);
            return http.postForEntity(path, Map.of("challengeId", pending.challengeId(), "code", correct),
                    String.class).getStatusCode().value();
        };
        try {
            var first = workers.submit(verifyConcurrently);
            var second = workers.submit(verifyConcurrently);
            assertThat(List.of(first.get(20, java.util.concurrent.TimeUnit.SECONDS),
                    second.get(20, java.util.concurrent.TimeUnit.SECONDS)))
                    .containsExactlyInAnyOrder(200, 400);
        } finally {
            workers.shutdownNow();
        }
        assertThat(jdbc.queryForObject(
                "select count(*) from sesiones_cliente s join clientes c on c.id = s.cliente_id where c.email = ?",
                Integer.class, email)).isEqualTo(1);
    }

    @Test
    void recoveryCodeResetsThePasswordOnlyOnceAndRevokesTheSession() throws Exception {
        RegisteredUser user = registerAndVerify("recovery", "foodie");
        var request = http.postForEntity("/api/v1/auth/forgot-password",
                Map.of("email", user.email()), String.class);
        assertThat(request.getStatusCode()).isEqualTo(HttpStatus.ACCEPTED);
        String code = extractCode(lastMail()).code();

        var workers = java.util.concurrent.Executors.newFixedThreadPool(2);
        var ready = new java.util.concurrent.CyclicBarrier(2);
        java.util.concurrent.Callable<Integer> reset = () -> {
            ready.await(10, java.util.concurrent.TimeUnit.SECONDS);
            return http.postForEntity("/api/v1/auth/reset-password", Map.of(
                    "email", user.email(), "code", code, "newPassword", "new-test-password"),
                    String.class).getStatusCode().value();
        };
        try {
            var first = workers.submit(reset);
            var second = workers.submit(reset);
            assertThat(List.of(first.get(20, java.util.concurrent.TimeUnit.SECONDS),
                    second.get(20, java.util.concurrent.TimeUnit.SECONDS)))
                    .containsExactlyInAnyOrder(200, 400);
        } finally {
            workers.shutdownNow();
        }
        assertThat(currentUser(user.token()).getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
        assertThat(http.postForEntity("/api/v1/auth/login", Map.of(
                "email", user.email(), "password", "new-test-password"), AuthResponse.class)
                .getStatusCode()).isEqualTo(HttpStatus.OK);
    }

    @Test
    void concurrentResendsUsingOneChallengeReturnOnlyOneReplacement() throws Exception {
        String username = unique("resend");
        String email = username + "@example.test";
        RegistrationResponse pending = register(email, username, "V32-safe-test-password",
                "restaurant_admin").getBody();
        assertThat(pending).isNotNull();

        java.util.concurrent.Callable<RegistrationResponse> resend = () -> {
            var response = http.postForEntity("/api/v1/auth/email/verification",
                    Map.of("email", email, "challengeId", pending.challengeId()),
                    RegistrationResponse.class);
            assertThat(response.getStatusCode()).isEqualTo(HttpStatus.ACCEPTED);
            return response.getBody();
        };
        var results = runTogether(resend, resend);
        assertThat(results).filteredOn(response -> response.challengeId() != null)
                .singleElement().satisfies(response ->
                        assertThat(response.requestedRole()).isEqualTo("restaurant_admin"));
        verify(lastMailChallenge(results), extractCode(lastMail()).code());
    }

    private static String lastMailChallenge(List<RegistrationResponse> responses) {
        return responses.stream().map(RegistrationResponse::challengeId)
                .filter(java.util.Objects::nonNull).findFirst().orElseThrow();
    }

    @Test
    void concurrentRecoveryRequestsLeaveJustOneActiveChallenge() throws Exception {
        RegisteredUser user = registerAndVerify("recoveryIssue", "foodie");
        java.util.concurrent.Callable<Integer> request = () ->
                http.postForEntity("/api/v1/auth/forgot-password",
                        Map.of("email", user.email()), String.class).getStatusCode().value();
        assertThat(runTogether(request, request)).containsExactly(202, 202);
        assertThat(jdbc.queryForObject("""
                select count(*) from tokens_recuperacion
                where identity_id = ? and purpose = 'PASSWORD_RESET' and consumed_at is null
                """, Integer.class, user.userId())).isEqualTo(1);
    }

    @Test
    void concurrentClientAndEmployeeClaimsCannotDuplicateAnEmail() throws Exception {
        String email = unique("identity") + "@example.test";
        assertThat(runTogether(() -> claimIdentity("client", email),
                () -> claimIdentity("employee", email.toUpperCase(java.util.Locale.ROOT))))
                .containsExactlyInAnyOrder(201, 409);
        assertThat(jdbc.queryForObject("""
                select count(*) from account_identity_registry where email_normalized = ?
                """, Integer.class, email)).isEqualTo(1);
    }

    private int claimIdentity(String type, String email) {
        try {
            transaction.executeWithoutResult(ignored -> {
                String id = UUID.randomUUID().toString();
                String username = unique(type);
                if ("client".equals(type)) {
                    users.saveAndFlush(User.builder().id(id).email(email).username(username)
                            .password("fixture-only").fullName("Synthetic client").build());
                } else {
                    employees.saveAndFlush(Employee.builder().id(id).email(email).username(username)
                            .password("fixture-only").fullName("Synthetic employee").role(Employee.Role.moderador).build());
                }
                identities.register(type, id, email, username);
            });
            return 201;
        } catch (org.springframework.web.server.ResponseStatusException duplicate) {
            return duplicate.getStatusCode().value();
        }
    }

    private static <T> List<T> runTogether(java.util.concurrent.Callable<T> first,
                                           java.util.concurrent.Callable<T> second) throws Exception {
        var workers = java.util.concurrent.Executors.newFixedThreadPool(2);
        var ready = new java.util.concurrent.CyclicBarrier(2);
        try {
            var left = workers.submit(() -> {
                ready.await(10, java.util.concurrent.TimeUnit.SECONDS);
                return first.call();
            });
            var right = workers.submit(() -> {
                ready.await(10, java.util.concurrent.TimeUnit.SECONDS);
                return second.call();
            });
            return List.of(left.get(20, java.util.concurrent.TimeUnit.SECONDS),
                    right.get(20, java.util.concurrent.TimeUnit.SECONDS));
        } finally {
            workers.shutdownNow();
        }
    }

    @Test
    void aDeniedSourceDoesNotConsumeTheIdentityAllowance(
            @Autowired co.edu.umb.foodies.backend.service.AuthRateLimitService limits) {
        String identity = UUID.randomUUID().toString();
        String source = UUID.randomUUID().toString();
        jdbc.update("""
                INSERT INTO auth_rate_limits (bucket_key, window_started_at, request_count)
                VALUES (?, CURRENT_TIMESTAMP, 99999)
                """, source);

        assertThat(limits.record(identity, source)).isTrue();
        assertThat(limits.record(identity, source)).isFalse();
        assertThat(jdbc.queryForObject("select request_count from auth_rate_limits where bucket_key = ?",
                Integer.class, identity)).isEqualTo(1);
        assertThat(jdbc.queryForObject("select request_count from auth_rate_limits where bucket_key = ?",
                Integer.class, source)).isEqualTo(100000);
        assertThat(limits.record(identity, UUID.randomUUID().toString())).isTrue();
    }

    @Test
    void imageOwnershipBlocksForeignReuseAndRollsBackAssociationWhenPostSaveFails() {
        RegisteredUser owner = registerAndVerify("imageOwner", "foodie");
        RegisteredUser other = registerAndVerify("imageOther", "foodie");
        String ownedUrl = recordAsset(owner.userId(), "owner");
        PostDTO post = postWithImage(ownedUrl);

        var created = postService.createPost(post, owner.userId());
        assertThat(created.getId()).isNotBlank();
        assertThat(assetRegistry.attachIfOwned("client", owner.userId(), ownedUrl, "post", created.getId()))
                .isTrue();
        assertThat(assetRegistry.attachIfOwned("client", owner.userId(), ownedUrl, "another-post", UUID.randomUUID().toString()))
                .isFalse();
        assertThatThrownBy(() -> postService.createPost(postWithImage(ownedUrl), owner.userId()))
                .isInstanceOf(org.springframework.web.server.ResponseStatusException.class);

        assertThatThrownBy(() -> postService.createPost(postWithImage(ownedUrl), other.userId()))
                .isInstanceOf(org.springframework.web.server.ResponseStatusException.class);
        assertThatThrownBy(() -> postService.createPost(
                postWithImage("https://arbitrary.example.test/not-owned.png"), owner.userId()))
                .isInstanceOf(org.springframework.web.server.ResponseStatusException.class);

        String rollbackUrl = recordAsset(owner.userId(), "rollback");
        doThrow(new DataIntegrityViolationException("synthetic persistence failure"))
                .when(postRepository).saveAndFlush(any(co.edu.umb.foodies.backend.model.Post.class));
        assertThatThrownBy(() -> postService.createPost(postWithImage(rollbackUrl), owner.userId()))
                .isInstanceOf(DataIntegrityViolationException.class);
        reset(postRepository);

        assertThat(jdbc.queryForObject(
                "select count(*) from cloudinary_assets where secure_url = ? and attached_at is null",
                Integer.class, rollbackUrl)).isEqualTo(1);
        assertThat(jdbc.queryForObject(
                "select count(*) from publicaciones where cliente_id = ?",
                Integer.class, owner.userId())).isEqualTo(1);

        String avatarUrl = recordAsset(owner.userId(), "avatar");
        assertThat(userService.updateAvatar(owner.userId(), owner.userId(), avatarUrl).getAvatarUrl())
                .isEqualTo(avatarUrl);
        assertThat(userService.updateAvatar(owner.userId(), owner.userId(), avatarUrl).getAvatarUrl())
                .isEqualTo(avatarUrl);
        assertThatThrownBy(() -> userService.updateAvatar(
                owner.userId(), owner.userId(), "https://arbitrary.example.test/avatar.png"))
                .isInstanceOf(org.springframework.web.server.ResponseStatusException.class);

        jdbc.update("update clientes set avatar_url = ? where id = ?",
                "https://legacy.example.test/historical.png", owner.userId());
        var legacyProfile = new co.edu.umb.foodies.backend.dto.request.UpdateProfileRequest();
        legacyProfile.setAvatarUrl("https://legacy.example.test/historical.png");
        assertThat(userService.updateProfile(owner.userId(), owner.userId(), legacyProfile).getAvatarUrl())
                .isEqualTo("https://legacy.example.test/historical.png");
    }

    @Test
    void concurrentFollowingIsIdempotentAndUpdatesProfileWithoutLoadingCollections() throws Exception {
        RegisteredUser follower = registerAndVerify("follow", "foodie");
        RegisteredUser followed = registerAndVerify("followed", "foodie");
        var results = runTogether(
                () -> status(HttpMethod.POST, "/api/v1/follows/" + followed.userId(), follower.token(), null),
                () -> status(HttpMethod.POST, "/api/v1/follows/" + followed.userId(), follower.token(), null));
        assertThat(results).containsExactly(200, 200);
        assertThat(count("SELECT COUNT(*) FROM seguidores WHERE seguidor_id = ? AND seguido_id = ?",
                follower.userId(), followed.userId())).isEqualTo(1);
        assertThat(count("SELECT COUNT(*) FROM notificaciones_cliente WHERE cliente_id = ? AND tipo = 'seguidor'",
                followed.userId())).isEqualTo(1);
        UserResponse profile = userService.getById(followed.userId(), follower.userId());
        assertThat(profile.getFollowersCount()).isEqualTo(1);
        assertThat(profile.getIsFollowing()).isTrue();
        var publicProfile = http.exchange("/api/v1/users/" + followed.userId(), HttpMethod.GET,
                new HttpEntity<>(headers(follower.token())), UserResponse.class);
        assertThat(publicProfile.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(publicProfile.getBody().getIsFollowing()).isTrue();
        assertThat(publicProfile.getBody().getEmail()).isNull();
        assertThat(status(HttpMethod.POST, "/api/v1/follows/" + follower.userId(), follower.token(), null)).isEqualTo(400);
        assertThatThrownBy(() -> jdbc.update("INSERT INTO seguidores (seguidor_id, seguido_id) VALUES (?, ?)",
                follower.userId(), follower.userId())).hasMessageContaining("ck_follow_distinct_accounts");
        assertThat(status(HttpMethod.DELETE, "/api/v1/follows/" + followed.userId(), follower.token(), null)).isEqualTo(200);
        assertThat(userService.getById(followed.userId(), follower.userId()).getIsFollowing()).isFalse();
    }

    @Test
    void concurrentLikesAndCommentsPreserveCountersAndSoftDeletionPreservesReferences() throws Exception {
        RegisteredUser author = registerAndVerify("review", "foodie");
        RegisteredUser reader = registerAndVerify("reader", "foodie");
        String postId = postService.createPost(postWithImage(null), author.userId()).getId();
        String otherId = postService.createPost(postWithImage(null), author.userId()).getId();
        String rootId = postService.addComment(postId, author.userId(), "Comentario raíz", null).getId();
        assertThatThrownBy(() -> postService.addComment(otherId, reader.userId(), "Inválido", rootId))
                .isInstanceOf(org.springframework.web.server.ResponseStatusException.class);
        assertThatThrownBy(() -> jdbc.update("""
                INSERT INTO comentarios (publicacion_id,cliente_id,parent_id,contenido)
                VALUES (?,?,?,'Respuesta inválida')
                """, otherId, reader.userId(), rootId)).isInstanceOf(DataIntegrityViolationException.class);
        String replyId = postService.addComment(postId, reader.userId(), "Respuesta", rootId).getId();
        assertThatThrownBy(() -> jdbc.update("UPDATE comentarios SET parent_id=? WHERE id=?", replyId, rootId))
                .isInstanceOf(DataIntegrityViolationException.class);
        var comments = "/api/v1/posts/" + postId + "/comments";
        var response = Map.of("content", "Respuesta concurrente", "parentId", rootId);
        assertThat(runTogether(() -> status(HttpMethod.POST, comments, reader.token(), response),
                () -> status(HttpMethod.POST, comments, reader.token(), response))).containsExactly(201, 201);
        assertThat(count("SELECT conteo_comentarios FROM publicaciones WHERE id=?", postId)).isEqualTo(4);

        doThrow(new DataIntegrityViolationException("Synthetic notification failure"))
                .when(notifications).save(any(co.edu.umb.foodies.backend.model.Notification.class));
        try {
            assertThat(status(HttpMethod.POST, comments, reader.token(), response)).isEqualTo(503);
        } finally {
            reset(notifications);
        }
        assertThat(count("SELECT conteo_comentarios FROM publicaciones WHERE id=?", postId)).isEqualTo(4);

        String like = "/api/v1/posts/" + postId + "/like";
        assertThat(runTogether(() -> status(HttpMethod.POST, like, reader.token(), null),
                () -> status(HttpMethod.POST, like, reader.token(), null))).containsExactly(200, 200);
        assertThat(count("SELECT COUNT(*) FROM likes WHERE publicacion_id=?", postId)).isZero();
        assertThat(count("SELECT conteo_likes FROM publicaciones WHERE id=?", postId)).isZero();
        assertThat(status(HttpMethod.POST, like, reader.token(), null)).isEqualTo(200);

        assertThat(status(HttpMethod.DELETE, "/api/v1/posts/" + postId, author.token(), null)).isEqualTo(204);
        assertThat(status(HttpMethod.GET, "/api/v1/posts/" + postId + "/comments", author.token(), null)).isEqualTo(404);
        assertThat(count("SELECT COUNT(*) FROM likes WHERE publicacion_id=?", postId)).isEqualTo(1);
        assertThat(count("SELECT COUNT(*) FROM comentarios WHERE publicacion_id=?", postId)).isEqualTo(4);
    }

    @Test
    void serializesPopulatedFeedAndCommentsWithOpenInViewDisabled() {
        RegisteredUser author = registerAndVerify("feedAuthor", "foodie");
        RegisteredUser viewer = registerAndVerify("feedViewer", "foodie");
        RegisteredUser owner = restaurantOwner("feedOwner");
        String restaurantId = UUID.randomUUID().toString();
        jdbc.update("""
                INSERT INTO restaurantes (id, owner_id, nombre, direccion, ciudad, categoria, estado)
                VALUES (?, ?, 'Restaurante de prueba', 'Dirección de prueba', 'Bogotá', 'Bistro', 'activo')
                """, restaurantId, owner.userId());
        String imageUrl = recordAsset(author.userId(), "feed-primary");
        String postId = postService.createPost(PostDTO.builder().restaurantId(restaurantId)
                .content("Primera reseña").imageUrl(imageUrl).rating(4.0).build(), author.userId()).getId();
        jdbc.update("""
                INSERT INTO imagenes_publicacion (publicacion_id, cliente_id, url, orden)
                VALUES (?, ?, 'https://example.test/secondary.png', 1)
                """, postId, author.userId());
        String secondPost = postService.createPost(PostDTO.builder().restaurantId(restaurantId)
                .content("Segunda reseña").build(), author.userId()).getId();
        String privatePost = postService.createPost(postWithImage(null), author.userId()).getId();
        jdbc.update("UPDATE publicaciones SET es_publica=false WHERE id=?", privatePost);
        postService.toggleLike(postId, viewer.userId());
        jdbc.update("UPDATE publicaciones SET conteo_likes=NULL WHERE id=?", postId);
        String commentId = postService.addComment(postId, viewer.userId(), "Comentario visible", null).getId();
        String hiddenComment = postService.addComment(postId, author.userId(), "Comentario oculto", null).getId();
        jdbc.update("UPDATE comentarios SET estado='oculto' WHERE id=?", hiddenComment);

        assertThat(environment.getProperty("spring.jpa.open-in-view", Boolean.class)).isFalse();
        var feed = http.getForEntity("/api/v1/posts/user/" + author.userId(), PostDTO[].class);
        assertThat(feed.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(feed.getBody()).extracting(PostDTO::getId).containsExactlyInAnyOrder(postId, secondPost);
        var authenticated = http.exchange("/api/v1/posts", HttpMethod.GET,
                new HttpEntity<>(headers(viewer.token())), tools.jackson.databind.JsonNode.class);
        assertThat(authenticated.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(authenticated.getHeaders().getCacheControl()).contains("no-store");
        assertThat(authenticated.getHeaders().getFirst("X-Content-Type-Options")).isEqualTo("nosniff");
        var post = authenticated.getBody().findValues("id").stream().anyMatch(id -> id.asText().equals(postId));
        assertThat(post).isTrue();
        assertThat(authenticated.getBody().findValues("id"))
                .extracting(tools.jackson.databind.JsonNode::asText).doesNotContain(privatePost);
        for (var row : authenticated.getBody()) {
            if (row.path("id").asText().equals(postId)) {
                assertThat(row.path("username").asText()).isEqualTo(author.username());
                assertThat(row.path("restaurantName").asText()).isEqualTo("Restaurante de prueba");
                assertThat(row.path("imageUrl").asText()).isEqualTo(imageUrl);
                assertThat(row.path("rating").isNumber()).isTrue();
                assertThat(row.path("rating").asDouble()).isEqualTo(4.0);
                assertThat(row.path("createdAt").isString()).isTrue();
                assertThat(java.time.LocalDateTime.parse(row.path("createdAt").asText())).isNotNull();
                assertThat(row.path("likesCount").asInt()).isEqualTo(1);
                assertThat(row.path("likedByMe").asBoolean()).isTrue();
                assertThat(row.has("user") || row.has("email") || row.has("password") || row.has("images")).isFalse();
            }
        }
        var ownFeed = http.exchange("/api/v1/posts/user/" + author.userId(), HttpMethod.GET,
                new HttpEntity<>(headers(author.token())), PostDTO[].class);
        assertThat(ownFeed.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(ownFeed.getBody()).extracting(PostDTO::getId).containsExactlyInAnyOrder(postId, secondPost, privatePost);

        var comments = http.getForEntity("/api/v1/posts/" + postId + "/comments", CommentDTO[].class);
        assertThat(comments.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(comments.getBody()).singleElement().satisfies(comment -> {
            assertThat(comment.getId()).isEqualTo(commentId);
            assertThat(comment.getAuthorName()).isEqualTo(viewer.username());
            assertThat(comment.getContent()).isEqualTo("Comentario visible");
        });
        assertThat(http.getForEntity("/api/v1/posts/" + privatePost + "/comments", String.class)
                .getStatusCode()).isEqualTo(HttpStatus.NOT_FOUND);

        var sessionFactory = entityManagerFactory.unwrap(org.hibernate.engine.spi.SessionFactoryImplementor.class);
        assertThat(sessionFactory.getJdbcServices().getDialect()).isInstanceOf(org.hibernate.dialect.MySQLDialect.class);
        var statistics = sessionFactory.getStatistics();
        boolean previous = statistics.isStatisticsEnabled();
        statistics.setStatisticsEnabled(true);
        try {
            long before = statistics.getPrepareStatementCount();
            assertThat(postService.getUserPosts(author.userId(), viewer.userId()))
                    .extracting(PostDTO::getId).containsExactlyInAnyOrder(postId, secondPost);
            long statementsForTwoPosts = statistics.getPrepareStatementCount() - before;
            assertThat(statementsForTwoPosts).isBetween(1L, 5L);
            for (int i = 0; i < 5; i++) {
                postService.createPost(PostDTO.builder().restaurantId(restaurantId)
                        .content("Reseña adicional " + i).build(), author.userId());
            }
            before = statistics.getPrepareStatementCount();
            assertThat(postService.getUserPosts(author.userId(), viewer.userId())).hasSize(7);
            assertThat(statistics.getPrepareStatementCount() - before).isEqualTo(statementsForTwoPosts);
        } finally {
            statistics.setStatisticsEnabled(previous);
        }
    }

    @Test
    void preservesMultipartContractAndCorsThroughEmbeddedTomcat() throws Exception {
        RegisteredUser author = registerAndVerify("multipartAuthor", "foodie");
        String publicId = unique("image");
        String secureUrl = "https://images.example.test/" + publicId + ".png";
        when(cloudinary.uploadFile(any(byte[].class), eq("png")))
                .thenReturn(new CloudinaryService.UploadResult(secureUrl, publicId, "png"));

        byte[] pixels;
        try (var buffer = new java.io.ByteArrayOutputStream()) {
            javax.imageio.ImageIO.write(new java.awt.image.BufferedImage(1, 1,
                    java.awt.image.BufferedImage.TYPE_INT_RGB), "png", buffer);
            pixels = buffer.toByteArray();
        }
        var multipart = new org.springframework.util.LinkedMultiValueMap<String, Object>();
        multipart.add("file", new org.springframework.core.io.ByteArrayResource(pixels) {
            @Override
            public String getFilename() {
                return "fixture.png";
            }
        });
        HttpHeaders uploadHeaders = headers(author.token());
        uploadHeaders.setContentType(org.springframework.http.MediaType.MULTIPART_FORM_DATA);
        var uploaded = http.postForEntity("/api/v1/files/upload", new HttpEntity<>(multipart, uploadHeaders),
                tools.jackson.databind.JsonNode.class);
        assertThat(uploaded.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        assertThat(uploaded.getBody().path("url").asText()).isEqualTo(secureUrl);
        assertThat(uploaded.getBody().path("publicId").asText()).isEqualTo(publicId);
        org.mockito.Mockito.verify(cloudinary).uploadFile(pixels, "png");

        String origin = "http://localhost:8080";
        HttpHeaders cors = new HttpHeaders();
        cors.setOrigin(origin);
        cors.setAccessControlRequestMethod(HttpMethod.POST);
        cors.setAccessControlRequestHeaders(List.of("Authorization", "Content-Type", "X-Platform"));
        var preflight = http.exchange("/api/v1/files/upload", HttpMethod.OPTIONS, new HttpEntity<>(cors), String.class);
        assertThat(preflight.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(preflight.getHeaders().getAccessControlAllowOrigin()).isEqualTo(origin);
        assertThat(preflight.getHeaders().getAccessControlAllowHeaders())
                .contains("Authorization", "Content-Type", "X-Platform");
        assertThat(preflight.getHeaders().getVary()).contains("Origin");

        clearInvocations(cloudinary);
        var tempDir = (java.io.File) servletContext.getAttribute(jakarta.servlet.ServletContext.TEMPDIR);
        var before = multipartTempFiles(tempDir.toPath());
        for (int part = 0; part < 50; part++) {
            multipart.add("extra" + part, "fixture");
        }
        var rejected = http.postForEntity("/api/v1/files/upload", new HttpEntity<>(multipart, uploadHeaders),
                tools.jackson.databind.JsonNode.class);
        assertThat(rejected.getStatusCode()).isEqualTo(HttpStatus.CONTENT_TOO_LARGE);
        assertThat(rejected.getBody().path("code").asText()).isEqualTo("PAYLOAD_TOO_LARGE");
        verifyNoInteractions(cloudinary);
        assertThat(multipartTempFiles(tempDir.toPath())).containsExactlyInAnyOrderElementsOf(before);
    }

    private static List<String> multipartTempFiles(java.nio.file.Path directory) throws java.io.IOException {
        try (var paths = java.nio.file.Files.walk(directory)) {
            return paths.filter(path -> path.getFileName().toString().startsWith("upload_"))
                    .map(java.nio.file.Path::toString).toList();
        }
    }

    @Test
    void rejectsExcessiveJsonNestingAndPreservesSecurityHeaders() {
        RegisteredUser author = registerAndVerify("jsonLimit", "foodie");
        HttpHeaders request = headers(author.token());
        request.setContentType(org.springframework.http.MediaType.APPLICATION_JSON);
        var malformed = http.postForEntity("/api/v1/posts",
                new HttpEntity<>("{\"unknown\":" + "[".repeat(65) + "0" + "]".repeat(65) + "}", request),
                tools.jackson.databind.JsonNode.class);
        assertThat(malformed.getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        assertThat(malformed.getBody().path("code").asText()).isEqualTo("VALIDATION_ERROR");
        var forbidden = http.exchange("/api/v1/restaurants/not-owned/status", HttpMethod.PUT,
                new HttpEntity<>("{}", request), String.class);
        assertThat(forbidden.getStatusCode()).isEqualTo(HttpStatus.FORBIDDEN);
        var unauthorized = http.getForEntity("/api/v1/reservations", String.class);
        assertThat(unauthorized.getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
        for (var response : List.of(malformed, forbidden, unauthorized)) {
            assertThat(response.getHeaders().getCacheControl()).contains("no-store");
            assertThat(response.getHeaders().getFirst("X-Content-Type-Options")).isEqualTo("nosniff");
        }
    }

    @Test
    void rejectsBcryptPasswordsOverSeventyTwoUtf8BytesForClientsAndStaff() throws Exception {
        RegisteredUser client = registerAndVerify("bcryptClient", "foodie");
        Employee employee = createEmployee("admin_sistema", true);
        String atLimit = "a".repeat(70) + "ñ";
        String passwordHash = passwordEncoder.encode(atLimit);
        jdbc.update("UPDATE clientes SET password=? WHERE id=?", passwordHash, client.userId());
        jdbc.update("UPDATE empleados SET password=? WHERE id=?", passwordHash, employee.getId());

        var clientWithoutChallengeRetry = HttpClient.newHttpClient();
        var loginUri = URI.create(http.getRootUri() + "/api/v1/auth/login");
        var json = new tools.jackson.databind.ObjectMapper();
        for (String email : List.of(client.email(), employee.getEmail())) {
            assertThat(http.postForEntity("/api/v1/auth/login",
                    Map.of("email", email, "password", atLimit), AuthResponse.class).getStatusCode())
                    .isEqualTo(HttpStatus.OK);
            var body = json.writeValueAsString(Map.of("email", email, "password", atLimit + "x"));
            var request = HttpRequest.newBuilder(loginUri).header("Content-Type", "application/json")
                    .POST(HttpRequest.BodyPublishers.ofString(body)).build();
            assertThat(clientWithoutChallengeRetry.send(request, HttpResponse.BodyHandlers.discarding()).statusCode())
                    .isEqualTo(401);
        }
    }

    @Test
    void restaurantLifecyclePreservesReservationsAndAnalyticsAndRevokesAccounts() {
        RegisteredUser customer = registerAndVerify("guest", "foodie");
        RegisteredUser first = restaurantOwner("ownerone");
        RegisteredUser second = restaurantOwner("ownertwo");
        Employee admin = createEmployee("admin_sistema", true);
        String adminToken = login(admin.getEmail());
        String name = unique("Local");
        Map<String, Object> restaurantBody = Map.of("name", name, "address", "Dirección sintética",
                "category", "Prueba", "ownerId", second.userId(), "status", "activo");
        String restaurantsRoute = "/api/v1/restaurants";
        assertThat(status(HttpMethod.POST, restaurantsRoute, customer.token(), restaurantBody)).isEqualTo(403);
        assertThatThrownBy(() -> jdbc.update("""
                INSERT INTO restaurantes (owner_id,nombre,direccion,ciudad,categoria)
                VALUES (?, 'Prueba', 'Dirección', 'Bogotá', 'Prueba')
                """, customer.userId())).isInstanceOf(DataIntegrityViolationException.class);
        assertThatThrownBy(() -> jdbc.update("""
                INSERT INTO restaurantes (owner_id,nombre,direccion,ciudad,categoria)
                VALUES (?, 'Prueba', 'Dirección', 'Bogotá', 'Prueba')
                """, UUID.randomUUID().toString())).isInstanceOf(DataIntegrityViolationException.class);

        var firstResponse = http.exchange(restaurantsRoute, HttpMethod.POST,
                new HttpEntity<>(restaurantBody, headers(first.token())), Map.class);
        assertThat(firstResponse.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        assertThat(firstResponse.getBody()).containsEntry("ownerId", first.userId()).containsEntry("status", "pendiente");
        String id = (String) firstResponse.getBody().get("id");
        String route = restaurantsRoute + "/" + id;
        assertThat(status(HttpMethod.POST, restaurantsRoute, first.token(), restaurantBody)).isEqualTo(201);
        assertThat(count("SELECT COUNT(*) FROM restaurantes WHERE owner_id=?", first.userId())).isEqualTo(2);
        assertThat(status(HttpMethod.PUT, route, second.token(), Map.of("name", "Intruso"))).isEqualTo(403);
        assertThat(status(HttpMethod.POST, route + "/menu", second.token(), Map.of("name", "Intruso"))).isEqualTo(403);
        assertThat(status(HttpMethod.PUT, route + "/status", first.token(), Map.of("status", "activo"))).isEqualTo(403);
        assertThat(status(HttpMethod.PUT, route + "/status", adminToken, Map.of("status", "activo"))).isEqualTo(409);
        assertThat(status(HttpMethod.PUT, "/api/v1/business/" + id + "/legal", first.token(), legalBody(first.userId()))).isEqualTo(200);
        assertThat(status(HttpMethod.PUT, route + "/status", adminToken, Map.of("status", "activo"))).isEqualTo(200);
        assertThat(status(HttpMethod.PUT, route + "/status", adminToken, Map.of("status", "activo"))).isEqualTo(409);
        assertThat(count("SELECT COUNT(*) FROM restaurantes WHERE id=? AND aprobado_por=?", id, admin.getId())).isEqualTo(1);
        assertThat(status(HttpMethod.POST, route + "/menu", first.token(), Map.of("name", "Plato", "price", 12))).isEqualTo(201);
        assertThat(http.getForEntity(route + "/menu", String.class).getBody()).contains("Plato");

        PostDTO review = postService.createPost(PostDTO.builder()
                .restaurantId(id).restaurantName("Nombre sustituido por el cliente").content("Reseña").build(),
                customer.userId());
        assertThat(review.getRestaurantId()).isEqualTo(id);

        var reservation = Map.of("restaurantId", id, "numPersonas", 2,
                "fechaReserva", java.time.LocalDate.now().plusDays(2).toString(), "horaReserva", "12:00:00");
        assertThat(status(HttpMethod.POST, "/api/v1/reservations", customer.token(), reservation)).isEqualTo(201);
        var listed = http.exchange("/api/v1/reservations?restaurantId=" + id, HttpMethod.GET,
                new HttpEntity<>(headers(first.token())), ReservationDTO[].class);
        assertThat(listed.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(listed.getBody()).singleElement().satisfies(row ->
                assertThat(row.getRestaurantId()).isEqualTo(id));
        var notice = http.exchange("/api/v1/notifications", HttpMethod.GET,
                new HttpEntity<>(headers(first.token())), String.class);
        assertThat(notice.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(notice.getBody()).contains("Nueva solicitud de reserva", " 2 personas el ", ", 12:00 p. m.");
        jdbc.update("INSERT INTO analiticas_restaurante (restaurante_id, fecha) VALUES (?,CURRENT_DATE)", id);
        jdbc.update("INSERT INTO horarios_restaurante (restaurante_id,dia_semana) VALUES (?,0)", id);
        jdbc.update("INSERT INTO promociones_restaurante (restaurante_id,titulo,valor_descuento,fecha_inicio,fecha_fin) VALUES (?,'Fixture',1,CURRENT_DATE,CURRENT_DATE)", id);
        jdbc.update("INSERT INTO imagenes_restaurante (restaurante_id,cliente_id,url) VALUES (?,?,'https://example.test/img.png')",
                id, first.userId());
        assertThatThrownBy(() -> jdbc.update("""
                INSERT INTO reportes_contenido (reporter_id,tipo_contenido,contenido_id,motivo)
                VALUES (?, 'restaurante', ?, 'Fixture')
                """, customer.userId(), UUID.randomUUID().toString())).isInstanceOf(DataIntegrityViolationException.class);
        jdbc.update("INSERT INTO cliente_restaurante_favorito (cliente_id,restaurante_id) VALUES (?,?)", customer.userId(), id);
        assertThatThrownBy(() -> jdbc.update("INSERT INTO cliente_restaurante_favorito (cliente_id,restaurante_id) VALUES (?,?)",
                customer.userId(), id)).isInstanceOf(DataIntegrityViolationException.class);
        assertThat(jdbc.update("DELETE FROM cliente_restaurante_favorito WHERE cliente_id=? AND restaurante_id=?",
                customer.userId(), id)).isEqualTo(1);
        assertThat(status(HttpMethod.DELETE, route, second.token(), null)).isEqualTo(403);
        assertThat(status(HttpMethod.DELETE, route, first.token(), null)).isEqualTo(204);
        assertThat(status(HttpMethod.GET, route, null, null)).isEqualTo(404);
        assertThat(count("SELECT COUNT(*) FROM publicaciones WHERE id=? AND restaurante_id=?",
                review.getId(), id)).isEqualTo(1);
        assertThat(status(HttpMethod.POST, "/api/v1/posts", customer.token(),
                Map.of("restaurantId", id, "content", "Reseña posterior a baja"))).isEqualTo(404);
        assertThat(status(HttpMethod.POST, "/api/v1/reservations", customer.token(), reservation)).isEqualTo(409);
        assertThat(status(HttpMethod.PUT, route + "/status", adminToken, Map.of("status", "activo"))).isEqualTo(409);
        for (String table : List.of("reservas", "analiticas_restaurante", "menu_restaurante",
                "horarios_restaurante", "promociones_restaurante", "imagenes_restaurante")) {
            assertThat(count("SELECT COUNT(*) FROM " + table + " WHERE restaurante_id=?", id)).as(table).isEqualTo(1);
        }

        assertThat(status(HttpMethod.DELETE, "/api/v1/users/" + customer.userId(), adminToken, null)).isEqualTo(204);
        assertThat(currentUser(customer.token()).getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
        assertThat(count("SELECT COUNT(*) FROM clientes WHERE id=? AND NOT is_active", customer.userId())).isEqualTo(1);
        assertThat(count("SELECT COUNT(*) FROM account_identity_registry WHERE identity_id=?", customer.userId())).isEqualTo(1);

        jdbc.update("UPDATE empleados SET is_active=FALSE WHERE id=?", admin.getId());
        assertThat(count("SELECT COUNT(*) FROM sesiones_empleado WHERE empleado_id=? AND activa", admin.getId())).isZero();
        assertThat(currentUser(adminToken).getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
    }

    private RegisteredUser restaurantOwner(String prefix) {
        RegisteredUser user = registerAndVerify(prefix, "restaurant_admin");
        jdbc.update("UPDATE clientes SET rol='restaurant_admin' WHERE id=?", user.userId());
        return new RegisteredUser(user.email(), user.username(), user.userId(), login(user.email()));
    }

    private String login(String email) {
        var response = http.postForEntity("/api/v1/auth/login",
                Map.of("email", email, "password", "V32-safe-test-password"), AuthResponse.class);
        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);
        return response.getBody().getToken();
    }

    private int count(String sql, Object... arguments) {
        return jdbc.queryForObject(sql, Integer.class, arguments);
    }

    @Test
    void mobileCommunityRoundTrip() {
        var author = registerAndVerify("mobileAuthor", "foodie");
        var viewer = registerAndVerify("mobileViewer", "foodie");
        var owner = restaurantOwner("mobileOwner");
        String id = UUID.randomUUID().toString();
        jdbc.update("INSERT INTO restaurantes(id,owner_id,nombre,direccion,ciudad,categoria,estado) VALUES(?,?,'Demo','Demo','Demo','Demo','activo')", id,owner.userId());
        String favorite = "/api/v1/favorites/" + id;
        for (int i=0; i<2; i++) assertThat(status(HttpMethod.PUT,favorite,viewer.token(),null)).isEqualTo(204);
        assertThat(jdbc.queryForObject("SELECT COUNT(*) FROM cliente_restaurante_favorito WHERE restaurante_id=?",Integer.class,id)).isOne();
        assertThat(status(HttpMethod.DELETE,favorite,author.token(),null)).isEqualTo(204);
        assertThat(http.exchange("/api/v1/favorites",HttpMethod.GET,new HttpEntity<>(headers(viewer.token())),String[].class).getBody()).containsExactly(id);
        assertThat(status(HttpMethod.DELETE,favorite,viewer.token(),null)).isEqualTo(204);
        var images = java.util.stream.IntStream.range(0,5).mapToObj(i -> recordAsset(author.userId(),"demo03-"+i)).toList();
        var dto = postService.createPost(PostDTO.builder().restaurantId(id).imageUrls(images).content("Demo")
                .rating(4.0).status("borrador").build(),author.userId());
        String path = "/api/v1/posts/"+dto.getId();
        assertThat(postService.getUserPosts(author.userId(),viewer.userId())).isEmpty();
        assertThat(status(HttpMethod.PUT,path,viewer.token(),Map.of("content","Otro"))).isIn(403,404);
        assertThat(status(HttpMethod.PUT,path,author.token(),Map.of("status","publicada"))).isEqualTo(204);
        assertThat(postService.getUserPosts(author.userId(),viewer.userId()).get(0).getImageUrls()).containsExactlyElementsOf(images);
        var stats = http.getForEntity("/api/v1/restaurants/"+id, Map.class).getBody();
        assertThat(stats.get("reviewsCount")).isEqualTo(1);
        assertThat(((Number)stats.get("ratingAverage")).doubleValue()).isEqualTo(4);
        var c = postService.addComment(dto.getId(),viewer.userId(),"Prueba",null);
        String comment = path+"/comments/"+c.getId();
        assertThat(status(HttpMethod.POST,"/api/v1/reports",author.token(),Map.of("type","comentario","id",c.getId(),"reason","Demo"))).isEqualTo(201);
        assertThat(status(HttpMethod.DELETE,comment,author.token(),null)).isEqualTo(404);
        assertThat(status(HttpMethod.DELETE,comment,viewer.token(),null)).isEqualTo(204);
        assertThat(postService.getComments(dto.getId(),viewer.userId())).isEmpty();
        var fresh = recordAsset(author.userId(),"edited");
        assertThat(status(HttpMethod.PUT,path,author.token(),Map.of("content","Corrección","rating",3,
                "imageUrls",List.of(images.get(1),fresh)))).isEqualTo(204);
        var updated = postService.getUserPosts(author.userId(),viewer.userId()).get(0);
        assertThat(updated.getRating()).isEqualTo(3.0);
        assertThat(updated.getImageUrls()).containsExactly(images.get(1),fresh);
        assertThat(status(HttpMethod.GET,"/api/v1/posts?page=0",viewer.token(),null)).isEqualTo(200);
        assertThat(postService.page(null,0)).hasSizeLessThanOrEqualTo(20);
        var root=postService.addComment(dto.getId(),author.userId(),"Raíz",null);
        var reply=postService.addComment(dto.getId(),viewer.userId(),"Respuesta",root.getId());
        var nested=postService.addComment(dto.getId(),author.userId(),"Nivel dos",reply.getId());
        assertThat(status(HttpMethod.POST,path+"/comments",viewer.token(),Map.of("content","Nivel tres","parentId",nested.getId()))).isEqualTo(400);
        jdbc.update("UPDATE publicaciones SET created_at=NOW()-INTERVAL 25 HOUR WHERE id=?",dto.getId());
        assertThat(status(HttpMethod.PUT,path,author.token(),Map.of("rating",1))).isEqualTo(409);
        assertThat(status(HttpMethod.PUT,path,author.token(),Map.of("status","oculta"))).isEqualTo(204);
        assertThat(http.getForEntity("/api/v1/restaurants/"+id, Map.class).getBody().get("reviewsCount")).isEqualTo(0);
        assertThat(status(HttpMethod.PUT,path,author.token(),Map.of("status","publicada"))).isEqualTo(204);
        assertThat(postService.getUserPosts(author.userId(),viewer.userId())).hasSize(1);
        assertThat(status(HttpMethod.POST,"/api/v1/users/me/deactivate",viewer.token(),null)).isEqualTo(204);
        assertThat(status(HttpMethod.GET,"/api/v1/auth/me",viewer.token(),null)).isEqualTo(401);
    }

    @Autowired co.edu.umb.foodies.backend.service.PublicationRetention retention;
    @Autowired co.edu.umb.foodies.backend.controller.AnalyticsController analytics;

    @Test
    void privateFollowAndSevenDayRetention(){
        var a=registerAndVerify("privateA","foodie");
        var b=registerAndVerify("privateB","foodie");
        String photo=recordAsset(a.userId(),"private");
        var p=postService.createPost(postWithImage(photo),a.userId());
        String follow="/api/v1/follows/"+a.userId(), request="/api/v1/social/requests/"+b.userId();
        String path="/api/v1/posts/"+p.getId();
        assertThat(status(HttpMethod.PUT,"/api/v1/social/privacy?enabled=true",a.token(),null)).isEqualTo(200);
        assertThat(postService.getUserPosts(a.userId(),null)).isEmpty();
        for(int i=0;i<2;i++)assertThat(status(HttpMethod.POST,follow,b.token(),null)).isEqualTo(200);
        assertThat(count("SELECT COUNT(*) FROM solicitudes_seguimiento WHERE destino=?",a.userId())).isOne();
        assertThat(status(HttpMethod.GET,path+"/comments",b.token(),null)).isEqualTo(404);
        assertThat(status(HttpMethod.POST,path+"/like",b.token(),null)).isEqualTo(404);
        assertThat(status(HttpMethod.PUT,request+"?approve=true",b.token(),null)).isEqualTo(404);
        assertThat(status(HttpMethod.PUT,request+"?approve=false",a.token(),null)).isEqualTo(200);
        assertThat(status(HttpMethod.POST,follow,b.token(),null)).isEqualTo(200);
        assertThat(status(HttpMethod.PUT,request+"?approve=true",a.token(),null)).isEqualTo(200);
        assertThat(postService.getUserPosts(a.userId(),b.userId())).hasSize(1);
        assertThat(status(HttpMethod.GET,path+"/comments",b.token(),null)).isEqualTo(200);
        assertThat(status(HttpMethod.PUT,path,a.token(),Map.of("content","Editada","rating",4))).isEqualTo(204);
        String history="/api/v1/social/revisions/"+p.getId();
        assertThat(http.exchange(history,HttpMethod.GET,new HttpEntity<>(headers(a.token())),String.class).getBody()).contains(photo);
        assertThat(http.exchange(history,HttpMethod.GET,new HttpEntity<>(headers(b.token())),String.class).getBody()).isEqualTo("[]");
        assertThat(status(HttpMethod.DELETE,follow,b.token(),null)).isEqualTo(200);
        assertThat(postService.getUserPosts(a.userId(),b.userId())).isEmpty();
        postService.deletePost(p.getId(),a.userId());
        assertThat(postService.getUserPosts(a.userId(),a.userId())).isEmpty();
        var now=java.time.LocalDateTime.now();
        retention.purge(now.plusDays(6));
        assertThat(count("SELECT COUNT(*) FROM revisiones_publicacion WHERE publicacion_id=?",p.getId())).isOne();
        retention.purge(now.plusDays(8));
        assertThat(count("SELECT COUNT(*) FROM revisiones_publicacion WHERE publicacion_id=?",p.getId())).isZero();
        assertThat(count("SELECT COUNT(*) FROM imagenes_publicacion WHERE publicacion_id=?",p.getId())).isZero();
        assertThat(count("SELECT COUNT(*) FROM publicaciones WHERE id=? AND contenido='' AND purged_at IS NOT NULL",p.getId())).isOne();
    }

    @Test
    void bookingCancellationIsOwnedTerminalAndSerialized() throws Exception {
        var owner=restaurantOwner("bookOwn");
        var other=restaurantOwner("bookOther");
        var food=registerAndVerify("bookFood","foodie");
        var guest=registerAndVerify("bookGuest","foodie");
        String id=UUID.randomUUID().toString();
        jdbc.update("INSERT INTO restaurantes(id,owner_id,nombre,direccion,ciudad,categoria,estado) VALUES(?,?,'Café','Calle','Demo','Café','activo')",id,owner.userId());
        String path="/api/v1/reservations", dashboard="/api/v1/business/"+id;
        var tomorrow=java.time.LocalDate.now().plusDays(2);
        java.util.function.Function<Integer,String> create=hour->{
            var request=Map.of("restaurantId",id,"numPersonas",2,"fechaReserva",tomorrow.toString(),"horaReserva",hour+":00:00");
            assertThat(status(HttpMethod.POST,path,food.token(),request)).isEqualTo(201);
            return jdbc.queryForObject("SELECT id FROM reservas WHERE restaurante_id=? AND HOUR(hora_reserva)=?",String.class,id,hour);
        };
        var cancel=Map.of("estado","cancelada","status","cancelada");
        var confirm=Map.of("estado","confirmada");
        var complete=Map.of("estado","completada");
        String pending=create.apply(11), uri=path+"/"+pending;
        assertThat(status(HttpMethod.PUT,uri,guest.token(),cancel)).isEqualTo(404);
        assertThat(status(HttpMethod.PUT,uri,other.token(),cancel)).isEqualTo(404);
        assertThat(status(HttpMethod.PUT,uri,food.token(),confirm)).isEqualTo(403);
        assertThat(status(HttpMethod.PUT,uri,food.token(),complete)).isEqualTo(403);
        assertThat(status(HttpMethod.PUT,uri,food.token(),Map.of("estado","cancelada","status","confirmada"))).isEqualTo(400);
        assertThat(status(HttpMethod.PUT,uri,owner.token(),complete)).isEqualTo(409);
        java.util.function.Supplier<List<?>> calendar=()->(List<?>)http.exchange(dashboard,HttpMethod.GET,
                new HttpEntity<>(headers(owner.token())),Map.class).getBody().get("calendar");
        assertThat(calendar.get()).hasSize(1);
        java.util.concurrent.Callable<Integer> submit=()->status(HttpMethod.PUT,uri,food.token(),cancel);
        assertThat(runTogether(submit,submit)).containsExactlyInAnyOrder(200,409);
        assertThat(calendar.get()).isEmpty();
        assertThat(status(HttpMethod.PUT,uri,owner.token(),confirm)).isEqualTo(409);
        assertThat(count("SELECT COUNT(*) FROM notificaciones_cliente WHERE cliente_id=? AND recurso_id=? AND titulo LIKE 'Reserva cancelada%'",owner.userId(),pending)).isOne();
        assertThat(count("SELECT COUNT(*) FROM reservas WHERE id=? AND estado='cancelada'",pending)).isOne();
        String future=path+"/"+create.apply(12);
        assertThat(status(HttpMethod.PUT,future,owner.token(),confirm)).isEqualTo(200);
        assertThat(status(HttpMethod.PUT,future,food.token(),cancel)).isEqualTo(200);
        assertThat(status(HttpMethod.PUT,future,food.token(),cancel)).isEqualTo(409);
        String byOwner=create.apply(13);
        assertThat(status(HttpMethod.PUT,path+"/"+byOwner,owner.token(),cancel)).isEqualTo(200);
        assertThat(count("SELECT COUNT(*) FROM notificaciones_cliente WHERE cliente_id=? AND recurso_id=?",food.userId(),byOwner)).isOne();
        String past=create.apply(14);
        assertThat(status(HttpMethod.PUT,path+"/"+past,owner.token(),confirm)).isEqualTo(200);
        jdbc.update("UPDATE reservas SET fecha_reserva=CURRENT_DATE-INTERVAL 2 DAY WHERE id=?",past);
        assertThat(status(HttpMethod.PUT,path+"/"+past,food.token(),cancel)).isEqualTo(409);
        assertThat(status(HttpMethod.PUT,path+"/"+past,owner.token(),cancel)).isEqualTo(409);
        assertThat(status(HttpMethod.PUT,path+"/"+past,owner.token(),complete)).isEqualTo(200);
        assertThat(status(HttpMethod.PUT,path+"/"+past,food.token(),cancel)).isEqualTo(409);
        assertThat(status(HttpMethod.PUT,path+"/"+past,owner.token(),confirm)).isEqualTo(409);
    }

    @Test
    void promotionCutoffIsPersistentOwnedAndBoundToTheDeactivation() throws Exception {
        var a=restaurantOwner("promoOwn");
        var other=restaurantOwner("promoOut");
        String id=UUID.randomUUID().toString();
        jdbc.update("INSERT INTO restaurantes(id,owner_id,nombre,direccion,ciudad,categoria,estado) VALUES(?,?,'Demo','Calle','Demo','Café','activo')",id,a.userId());
        String path="/api/v1/business/"+id+"/offers";
        var today=java.time.LocalDate.now(java.time.ZoneId.of("America/Bogota"));
        var input=Map.of("title","Oferta","kind","fijo","value",50,"start",today.minusDays(1).toString(),"end",today.plusDays(5).toString());
        assertThat(status(HttpMethod.POST,path,a.token(),input)).isEqualTo(201);
        assertThat(status(HttpMethod.POST,path,a.token(),Map.of("title","x","kind","porcentaje","value",101,"start",today.toString(),"end",today.toString()))).isEqualTo(400);
        String item=jdbc.queryForObject("SELECT id FROM promociones_restaurante WHERE restaurante_id=?",String.class,id);
        String uri=path+"/"+item;
        String rev="SELECT DATE_FORMAT(desactivada_at,'%Y-%m-%dT%H:%i:%s.%fZ') FROM promociones_restaurante WHERE id=?";
        assertThat(status(HttpMethod.DELETE,uri,other.token(),null)).isEqualTo(403);
        java.util.concurrent.Callable<Integer> stop=()->status(HttpMethod.DELETE,uri,a.token(),null);
        assertThat(runTogether(stop,stop)).containsExactly(200,200);
        String stamp=jdbc.queryForObject(rev,String.class,item);
        assertThat(stamp).isNotNull();
        assertThat(http.getForObject("/api/v1/restaurants/"+id+"/promotions",String.class)).isEqualTo("[]");
        assertThat(status(HttpMethod.DELETE,uri,a.token(),null)).isEqualTo(200);
        assertThat(jdbc.queryForObject(rev,String.class,item)).isEqualTo(stamp);
        String restart=uri+"/reactivate?revision="+stamp;
        assertThat(status(HttpMethod.PUT,restart,other.token(),null)).isEqualTo(403);
        assertThat(status(HttpMethod.PUT,restart,a.token(),null)).isEqualTo(200);
        assertThat(status(HttpMethod.DELETE,uri,a.token(),null)).isEqualTo(200);
        assertThat(status(HttpMethod.PUT,restart,a.token(),null)).isEqualTo(409);
        var archive=uri+"/archive?revision="+jdbc.queryForObject(rev,String.class,item);
        assertThat(status(HttpMethod.DELETE,archive,other.token(),null)).isEqualTo(403);
        assertThat(status(HttpMethod.DELETE,archive,a.token(),null)).isEqualTo(200);
        assertThat(status(HttpMethod.DELETE,archive,a.token(),null)).isEqualTo(200);

        // New service instances read the persisted window even after restart.
        String controlled=UUID.randomUUID().toString();
        jdbc.update("INSERT INTO promociones_restaurante(id,restaurante_id,titulo,valor_descuento,fecha_inicio,fecha_fin,activa) VALUES(?,?,'test',25,'2035-01-01','2035-12-31',1)",controlled,id);
        java.util.function.LongFunction<co.edu.umb.foodies.backend.service.PromotionLifecycle> clock=seconds->
            new co.edu.umb.foodies.backend.service.PromotionLifecycle(jdbc,java.time.Clock.fixed(
                java.time.Instant.parse("2035-02-01T12:00:00Z").plusSeconds(seconds),java.time.ZoneOffset.UTC));
        clock.apply(0).deactivate(id,controlled);
        assertThat(clock.apply(0).list(id)).hasSize(1);
        String first=jdbc.queryForObject(rev,String.class,controlled);
        assertThat(first).isEqualTo("2035-02-01T12:00:00.000000Z");
        assertThat(clock.apply(86399).list(id)).hasSize(1);
        clock.apply(86399).reactivate(id,controlled,first);
        clock.apply(86400).expire();
        assertThat(clock.apply(86400).list(id)).hasSize(1);
        clock.apply(86401).deactivate(id,controlled);
        clock.apply(86402).expire();
        assertThat(clock.apply(172800).list(id)).hasSize(1);
        assertThat(clock.apply(172801).list(id)).isEmpty();
        String second=jdbc.queryForObject(rev,String.class,controlled);
        org.assertj.core.api.Assertions.assertThatThrownBy(()->clock.apply(172801).reactivate(id,controlled,second))
                .isInstanceOf(org.springframework.web.server.ResponseStatusException.class);
        clock.apply(172801).expire();
        clock.apply(172802).expire();
        assertThat(count("SELECT COUNT(*) FROM promociones_restaurante WHERE id=? AND retirada_at='2035-02-03 12:00:01'",controlled)).isOne();
        jdbc.update("INSERT INTO promociones_restaurante(id,restaurante_id,titulo,valor_descuento,fecha_inicio,fecha_fin,activa) VALUES(UUID(),?,'legacy',25,'2020-01-01','2020-12-31',0)",id);
        clock.apply(200000).expire();
        assertThat(clock.apply(200000).list(id)).hasSize(1);
    }

    @Test
    void managerWorkflowsAndExports() throws Exception {
        var a=restaurantOwner("managerA");
        var other=restaurantOwner("managerB");
        var food=registerAndVerify("reporter","foodie");
        String id=UUID.randomUUID().toString();
        jdbc.update("INSERT INTO restaurantes(id,owner_id,nombre,direccion,ciudad,categoria,estado) VALUES(?,?,'Café','Calle','Demo','Café','activo')",id,a.userId());
        String path="/api/v1/restaurants/"+id,base="/api/v1/business/"+id;
        assertThat(status(HttpMethod.GET,base,other.token(),null)).isEqualTo(403);
        assertThat(status(HttpMethod.POST,path+"/menu",other.token(),Map.of("name","Pan","price",500))).isEqualTo(403);
        assertThat(status(HttpMethod.POST,path+"/menu",a.token(),Map.of("name","Pan","price",500))).isEqualTo(201);
        String item=jdbc.queryForObject("SELECT id FROM menu_restaurante WHERE restaurante_id=?",String.class,id);
        assertThat(status(HttpMethod.PUT,path+"/menu/"+item,a.token(),Map.of("price",750,"isAvailable",false))).isEqualTo(200);
        assertThat(http.getForObject(path+"/menu",String.class)).isEqualTo("[]");
        assertThat(status(HttpMethod.DELETE,path+"/menu/"+item,a.token(),null)).isEqualTo(204);
        assertThat(count("SELECT COUNT(*) FROM historial_menu WHERE plato_id=?",item)).isEqualTo(3);
        var today=java.time.LocalDate.now(BOGOTA); // El panel cuenta por día de Bogotá.
        var offer=Map.of("title","Dos por uno","kind","porcentaje","value",50,"start",today.minusDays(1).toString(),"end",today.plusDays(2).toString());
        assertThat(status(HttpMethod.POST,base+"/offers",other.token(),offer)).isEqualTo(403);
        assertThat(status(HttpMethod.POST,base+"/offers",a.token(),offer)).isEqualTo(201);
        assertThat(http.getForObject(path+"/promotions",String.class)).contains("Dos por uno");
        assertThat(status(HttpMethod.PUT,base+"/hours",a.token(),Map.of("day",1,"opens","09:00","closes","19:00"))).isEqualTo(200);
        assertThat(status(HttpMethod.PUT,base+"/hours",a.token(),Map.of("date",today.toString(),"closed",true))).isEqualTo(200);
        var future=today.plusDays(9);
        var reservation=Map.of("restaurantId",id,"numPersonas",2,"fechaReserva",future.toString(),"horaReserva","13:00:00");
        assertThat(status(HttpMethod.PUT,base+"/hours",a.token(),Map.of("date",future.toString(),"closed",true))).isEqualTo(200);
        assertThat(status(HttpMethod.POST,"/api/v1/reservations",food.token(),reservation)).isEqualTo(409);
        assertThat(status(HttpMethod.POST,base+"/gallery",a.token(),Map.of("url",recordAsset(other.userId(),"bad")))).isEqualTo(403);
        assertThat(status(HttpMethod.POST,base+"/gallery",a.token(),Map.of("url",recordAsset(a.userId(),"gallery")))).isEqualTo(200);
        var post=postService.createPost(PostDTO.builder().content("Buen café").rating(4.0).restaurantId(id).build(),food.userId());
        assertThat(status(HttpMethod.PUT,base+"/reviews/"+post.getId(),a.token(),Map.of("text","Gracias"))).isEqualTo(200);
        assertThat(http.getForObject(path+"/details",String.class)).contains("Gracias");
        assertThat(status(HttpMethod.PUT,base+"/reviews/"+post.getId(),a.token(),Map.of("text","Muchas gracias"))).isEqualTo(200);
        assertThat(count("SELECT COUNT(*) FROM historial_respuesta WHERE publicacion_id=? AND respuesta='Gracias'",post.getId())).isOne();
        assertThat(status(HttpMethod.POST,path+"/visit",food.token(),null)).isEqualTo(204);
        jdbc.update("INSERT INTO analiticas_restaurante(id,restaurante_id,fecha,visitas_perfil) VALUES(UUID(),?,?,5)",id,today.minusDays(1));
        for(String state:List.of("pendiente","confirmada","cancelada","completada"))
            jdbc.update("INSERT INTO reservas(id,restaurante_id,cliente_id,num_personas,fecha_reserva,hora_reserva,estado) VALUES(UUID(),?,?,2,?,'12:30',?)",id,food.userId(),today,state);
        assertThat(status(HttpMethod.GET,base,a.token(),null)).isEqualTo(200);
        String range="?from="+today+"&to="+today;
        assertThat(status(HttpMethod.GET,base+"/analytics"+range,other.token(),null)).isEqualTo(403);
        var report=http.exchange(base+"/analytics"+range,HttpMethod.GET,new HttpEntity<>(headers(a.token())),Map.class).getBody();
        assertThat(((Map)report.get("current")).get("visitas").toString()).isEqualTo("1");
        assertThat(((Map)report.get("current")).get("reservas").toString()).isEqualTo("3");
        assertThat(((Map)report.get("previous")).get("visitas").toString()).isEqualTo("5");
        for(String format:List.of("pdf","xlsx")){
            String url=base+"/export"+range+"&format="+format;
            assertThat(status(HttpMethod.GET,url,other.token(),null)).isEqualTo(403);
            byte[] bytes=http.exchange(url,HttpMethod.GET,new HttpEntity<>(headers(a.token())),byte[].class).getBody();
            if(format.equals("pdf")){
                assertThat(new String(bytes,java.nio.charset.StandardCharsets.US_ASCII)).startsWith("%PDF-").contains("Visitas").endsWith("%%EOF\n");
            } else {
                try(var zip=new java.util.zip.ZipInputStream(new java.io.ByteArrayInputStream(bytes))){
                    int parts=0;
                    while(zip.getNextEntry()!=null){
                        var parser=javax.xml.parsers.DocumentBuilderFactory.newInstance().newDocumentBuilder();
                        parser.parse(new java.io.ByteArrayInputStream(zip.readAllBytes()));
                        parts++;
                    }
                    assertThat(parts).isEqualTo(11); // seis hojas y cinco elementos OOXML
                }
            }
        }
        assertThat(status(HttpMethod.PUT,base+"/schedule?frequency=semanal",a.token(),null)).isEqualTo(200);
        analytics.generate(today.plusDays(1));
        analytics.generate(today.plusDays(1));
        assertThat(count("SELECT COUNT(*) FROM informes_generados WHERE restaurante_id=?",id)).isOne();
        assertThat(status(HttpMethod.PUT,base+"/schedule?frequency=mensual",a.token(),null)).isEqualTo(200);
        var edge=java.time.LocalDate.of(2028,1,31);
        jdbc.update("UPDATE informes_programados SET siguiente=? WHERE restaurante_id=?",edge,id);
        assertThat(status(HttpMethod.PUT,base+"/schedule?frequency=mensual",a.token(),null)).isEqualTo(200);
        analytics.generate(edge);
        assertThat(count("SELECT COUNT(*) FROM informes_programados WHERE restaurante_id=? AND siguiente='2028-02-29'",id)).isOne();
        assertThat(status(HttpMethod.PUT,base+"/schedule?frequency=off",a.token(),null)).isEqualTo(200);
        assertThat(count("SELECT COUNT(*) FROM informes_programados WHERE restaurante_id=?",id)).isZero();
    }

    @Test
    void capacityAdmissionAndTeamAreScopedAndAtomic() throws Exception {
        var owner=restaurantOwner("seatOwner");
        var other=restaurantOwner("seatOther");
        var food=registerAndVerify("seatUser","foodie");
        var member=registerAndVerify("seatStaff","foodie");
        String id=UUID.randomUUID().toString(), base="/api/v1/business/"+id,team="/api/v1/team/"+id;
        jdbc.update("INSERT INTO restaurantes(id,owner_id,nombre,direccion,ciudad,categoria,estado) VALUES(?,?,'Sala','Calle','Demo','Café','activo')",id,owner.userId());
        assertThat(status(HttpMethod.PUT,base+"/capacity",other.token(),Map.of("seats",2))).isEqualTo(403);
        assertThat(status(HttpMethod.PUT,base+"/capacity",owner.token(),Map.of("seats",2))).isEqualTo(200);
        assertThat(status(HttpMethod.PUT,base+"/capacity",owner.token(),Map.of("seats",0))).isEqualTo(400);
        var day=java.time.LocalDate.now().plusDays(3);
        var request=Map.of("restaurantId",id,"numPersonas",2,"fechaReserva",day.toString(),"horaReserva","14:00:00");
        assertThat(runTogether(()->status(HttpMethod.POST,"/api/v1/reservations",food.token(),request),
            ()->status(HttpMethod.POST,"/api/v1/reservations",member.token(),request))).containsExactlyInAnyOrder(201,409);
        assertThat(status(HttpMethod.PUT,base+"/capacity",owner.token(),Map.of("seats",1))).isEqualTo(409);
        var code=jdbc.queryForObject("SELECT codigo_ingreso FROM reservas WHERE restaurante_id=?",String.class,id);
        assertThat(code).matches("[A-F0-9]{20}");
        var proof=Map.of("code",code);
        assertThat(status(HttpMethod.POST,base+"/admission",other.token(),proof)).isEqualTo(403);
        assertThat(status(HttpMethod.POST,base+"/admission",owner.token(),proof)).isEqualTo(409);
        var invite=Map.of("username",member.username(),"job","Recepción","permission","agenda");
        assertThat(status(HttpMethod.POST,base+"/team",owner.token(),invite)).isEqualTo(200);
        assertThat(status(HttpMethod.POST,base+"/team",owner.token(),invite)).isEqualTo(409);
        assertThat(status(HttpMethod.PUT,team,member.token(),Map.of("accept",true))).isEqualTo(200);
        assertThat(status(HttpMethod.GET,team+"/capacity?day="+day,member.token(),null)).isEqualTo(200);
        assertThat(status(HttpMethod.POST,team+"/admission",member.token(),proof)).isEqualTo(403);
        String staff=base+"/team/"+member.userId();
        assertThat(status(HttpMethod.PUT,staff,owner.token(),Map.of("job","Puerta","permission","recepcion"))).isEqualTo(200);
        assertThat(count("SELECT COUNT(*) FROM notificaciones_cliente WHERE tipo='equipo' AND cliente_id=?",member.userId())).isEqualTo(2);
        var now=java.time.LocalDateTime.now(java.time.ZoneId.of("America/Bogota"));
        assertThat(co.edu.umb.foodies.backend.controller.VenueController.inWindow(now,now.minusMinutes(30))).isTrue();
        assertThat(co.edu.umb.foodies.backend.controller.VenueController.inWindow(now,now.plusMinutes(30))).isFalse();
        jdbc.update("UPDATE reservas SET estado='confirmada',fecha_reserva=?,hora_reserva=? WHERE restaurante_id=?",now.toLocalDate(),now.toLocalTime(),id);
        assertThat(runTogether(()->status(HttpMethod.POST,team+"/admission",member.token(),proof),
            ()->status(HttpMethod.POST,base+"/admission",owner.token(),proof))).containsExactlyInAnyOrder(200,409);
        assertThat(count("SELECT COUNT(*) FROM reservas WHERE restaurante_id=? AND ingreso_at IS NOT NULL AND ingreso_por IS NOT NULL",id)).isOne();
        assertThat(status(HttpMethod.DELETE,staff,owner.token(),null)).isEqualTo(200);
        assertThat(status(HttpMethod.GET,team+"/capacity?day="+day,member.token(),null)).isEqualTo(403);
    }

    @Test
    void statisticalGroupsRequireSeparateOwnersAndCurrentConsent(){
        var owner=restaurantOwner("benchA");
        var day=java.time.LocalDate.now(BOGOTA);
        String id=UUID.randomUUID().toString(),category="test"+id.substring(0,8);
        String insert="INSERT INTO restaurantes(id,owner_id,nombre,direccion,ciudad,categoria,estado) VALUES(?,?,'Local','Calle','Demo',?,'activo')";
        jdbc.update(insert,id,owner.userId(),category);
        String path="/api/v1/business/"+id+"/analytics?from="+day+"&to="+day;
        java.util.function.Supplier<Map> metrics=()->http.exchange(path,HttpMethod.GET,new HttpEntity<>(headers(owner.token())),Map.class).getBody();
        for(int i=0;i<3;i++){
            if(i==2)assertThat(((Map)metrics.get().get("peers")).size()).isZero();
            String rid=UUID.randomUUID().toString();
            jdbc.update(insert,rid,restaurantOwner("benchB"+i).userId(),category);
            jdbc.update("INSERT INTO analiticas_restaurante(id,restaurante_id,fecha,visitas_perfil) VALUES(UUID(),?,?,?)",rid,day,2+i);
        }
        var peers=(Map)metrics.get().get("peers");
        assertThat(((Number)peers.get("visitas")).doubleValue()).isEqualTo(3.0);
        assertThat(peers.containsKey("owner_id")).isFalse();
        String last=null;
        for(int i=0;i<5;i++){
            var visitor=registerAndVerify("benchC"+i,"foodie");
            jdbc.update("INSERT INTO reservas(id,restaurante_id,cliente_id,num_personas,fecha_reserva,hora_reserva,estado) VALUES(UUID(),?,?,2,?,'12:30','completada')",id,visitor.userId(),day);
            if(i==4)assertThat((List<?>)metrics.get().get("audience")).isEmpty();
            last=visitor.token();
            assertThat(status(HttpMethod.PUT,"/api/v1/social/analytics-consent",last,Map.of("consent",true,"age","25-34"))).isEqualTo(200);
        }
        assertThat((List<?>)metrics.get().get("audience")).hasSize(1);
        assertThat(status(HttpMethod.DELETE,"/api/v1/social/analytics-consent",last,null)).isEqualTo(200);
        assertThat((List<?>)metrics.get().get("audience")).isEmpty();
    }

    @Test
    void publicRegistrationRejectsUnknownTerms(){
        for(var terms:List.of("","DEMO-2025-01")){
            var request=Map.of("email","oldterms@demo.test","fullName","Cliente local","username","oldterms",
               "password",UUID.randomUUID()+"Aa9!", "acceptedTerms",terms,"role","foodie");
            assertThat(http.postForEntity("/api/v1/auth/register",request,String.class).getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        }
        assertThat(count("SELECT COUNT(*) FROM clientes WHERE username=?","oldterms")).isZero();
    }

    @Test
    void consentIsOptionalAndRevocable(){
        var food=registerAndVerify("consent","foodie");
        String path="/api/v1/social/analytics-consent";
        var receipt=http.exchange(path+"/terms",HttpMethod.GET,new HttpEntity<>(headers(food.token())),Map.class).getBody();
        assertThat(receipt.get("version")).isEqualTo("DEMO-2026-01");
        assertThat(receipt.get("epoch")).isNotNull();
        assertThat(count("SELECT COUNT(*) FROM clientes WHERE id=? AND terminos_at IS NOT NULL AND terminos_version='DEMO-2026-01'",food.userId())).isOne();
        assertThat(status(HttpMethod.PUT,path,food.token(),Map.of("age","25-34"))).isEqualTo(400);
        assertThat(status(HttpMethod.PUT,path,food.token(),Map.of("age","25-34","consent",true))).isEqualTo(200);
        assertThat(status(HttpMethod.GET,path,food.token(),null)).isEqualTo(200);
        assertThat(count("SELECT COUNT(*) FROM consentimiento_analitica WHERE cliente_id=?",food.userId())).isOne();
        assertThat(status(HttpMethod.DELETE,path,food.token(),null)).isEqualTo(200);
        assertThat(count("SELECT COUNT(*) FROM consentimiento_analitica WHERE cliente_id=?",food.userId())).isZero();
    }

    @Test
    void escalationSuspensionReportsAndExpiry(){
        var a=registerAndVerify("unsafeOwn","foodie");
        var b=registerAndVerify("unsafeObs","foodie");
        var staff=login(createEmployee("moderador",true).getEmail());
        var admin=login(createEmployee("admin_sistema",true).getEmail());
        var post=postService.createPost(postWithImage(recordAsset(a.userId(),"abuse")),a.userId());
        assertThat(status(HttpMethod.POST,"/api/v1/reports",b.token(),Map.of("type","publicacion","id",post.getId(),"reason","spam"))).isEqualTo(201);
        var report=jdbc.queryForObject("SELECT id FROM reportes_contenido WHERE contenido_id=?",String.class,post.getId());
        String path="/api/v1/staff/"+report;
        var suspend=Map.of("action","baneado","note","Prueba");
        assertThat(status(HttpMethod.PUT,path,staff,suspend)).isEqualTo(403);
        assertThat(status(HttpMethod.PUT,path,staff,Map.of("action","escalado","note","Revisión"))).isEqualTo(200);
        assertThat(status(HttpMethod.PUT,path,staff,suspend)).isEqualTo(409);
        assertThat(status(HttpMethod.PUT,path,admin,suspend)).isEqualTo(200);
        assertThat(status(HttpMethod.PUT,path,admin,suspend)).isEqualTo(409);
        assertThat(currentUser(a.token()).getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
        var today=java.time.LocalDate.now(java.time.ZoneId.of("America/Bogota"));
        String url="/api/v1/staff/export?from="+today.minusDays(1)+"&to="+today.plusDays(1)+"&state=resuelto&type=publicacion&format=";
        assertThat(status(HttpMethod.GET,url+"pdf",b.token(),null)).isEqualTo(403);
        for(String fmt:List.of("pdf","xlsx")){
            byte[] bytes=http.exchange(url+fmt,HttpMethod.GET,new HttpEntity<>(headers(staff)),byte[].class).getBody();
            assertThat(new String(bytes,java.nio.charset.StandardCharsets.ISO_8859_1)).startsWith(fmt.equals("pdf")?"%PDF":"PK");
        }
        jdbc.update("UPDATE sanciones_cliente SET desde=UTC_TIMESTAMP()-INTERVAL 2 DAY,hasta=UTC_TIMESTAMP()-INTERVAL 1 DAY WHERE reporte_id=?",report);
        actions.expireSanctions();
        assertThat(count("SELECT COUNT(*) FROM clientes WHERE id=? AND is_active=1",a.userId())).isOne();
        assertThat(currentUser(a.token()).getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
    }

    @Test
    void controlledAdmissionBoundaries(){
        var at=java.time.LocalDateTime.of(2026,12,31,23,50);
        co.edu.umb.foodies.backend.controller.VenueController.validateEntry("confirmada",false,at,at.minusMinutes(30));
        for(var scenario:List.of("TOO_EARLY","EXPIRED","CANCELLED","ALREADY_USED","NOT_CONFIRMED")){
            var state=scenario.equals("CANCELLED")?"cancelada":scenario.equals("NOT_CONFIRMED")?"pendiente":"confirmada";
            var now=scenario.equals("TOO_EARLY")?at.minusMinutes(31):scenario.equals("EXPIRED")?at.plusMinutes(30):at;
            var failure=org.junit.jupiter.api.Assertions.assertThrows(co.edu.umb.foodies.backend.service.BookingFailure.class,
              ()->co.edu.umb.foodies.backend.controller.VenueController.validateEntry(state,scenario.equals("ALREADY_USED"),at,now));
            assertThat(failure.code).isEqualTo(scenario);
        }
    }

    @Test
    void adminLiftIsAuditedAndKeepsIndependentBlocks(){
        var a=registerAndVerify("liftedOwn","foodie");
        var b=registerAndVerify("liftedObs","foodie");
        var staff=login(createEmployee("moderador",true).getEmail());
        var admin=login(createEmployee("admin_sistema",true).getEmail());
        for(String resource:List.of("me","venues","sanctions"))
            assertThat(status(HttpMethod.GET,"/api/v1/staff/"+resource,admin,null)).isEqualTo(200);
        var post=postService.createPost(postWithImage(recordAsset(a.userId(),"lift")),a.userId());
        assertThat(status(HttpMethod.POST,"/api/v1/reports",b.token(),Map.of("type","publicacion","id",post.getId(),"reason","spam"))).isEqualTo(201);
        String report=jdbc.queryForObject("SELECT id FROM reportes_contenido WHERE contenido_id=?",String.class,post.getId());
        String path="/api/v1/staff/sanctions/"+report+"/lift";
        assertThat(status(HttpMethod.PUT,"/api/v1/staff/"+report,admin,Map.of("action","baneado","note","Prueba"))).isEqualTo(200);
        var reason=Map.of("reason","Decisión revisada");
        assertThat(status(HttpMethod.PUT,path,staff,reason)).isEqualTo(403);
        assertThat(status(HttpMethod.PUT,path,admin,Map.of("reason",""))).isEqualTo(400);
        jdbc.update("UPDATE clientes SET bloqueo_temporal=0 WHERE id=?",a.userId());
        assertThat(status(HttpMethod.PUT,path,admin,reason)).isEqualTo(200);
        assertThat(status(HttpMethod.PUT,path,admin,reason)).isEqualTo(409);
        assertThat(count("SELECT COUNT(*) FROM clientes WHERE id=? AND is_active=0",a.userId())).isOne();
        assertThat(count("SELECT COUNT(*) FROM sanciones_cliente WHERE reporte_id=? AND levantada_por IS NOT NULL",report)).isOne();
        assertThat(currentUser(a.token()).getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
    }

    @Autowired co.edu.umb.foodies.backend.controller.StaffController actions;

    @Test
    void staffModerationAndTicketTransitions(){
        var a=registerAndVerify("caseOwner","foodie");
        var b=registerAndVerify("caseOther","foodie");
        var mod=createEmployee("moderador",true);
        var staff=login(mod.getEmail());
        var admin=login(createEmployee("admin_sistema",true).getEmail());
        assertThat(status(HttpMethod.GET,"/api/v1/personnel",staff,null)).isEqualTo(403);
        assertThat(status(HttpMethod.GET,"/api/v1/staff",a.token(),null)).isEqualTo(403);
        var post=postService.createPost(postWithImage(recordAsset(a.userId(),"report")),a.userId());
        assertThat(status(HttpMethod.POST,"/api/v1/reports",b.token(),Map.of("type","publicacion","id",post.getId(),"reason","spam"))).isEqualTo(201);
        var reportId=jdbc.queryForObject("SELECT id FROM reportes_contenido WHERE contenido_id=?",String.class,post.getId());
        assertThat(status(HttpMethod.GET,"/api/v1/staff",staff,null)).isEqualTo(200);
        var action=Map.of("action","oculto","note","Sintético");
        assertThat(status(HttpMethod.PUT,"/api/v1/staff/"+reportId,staff,action)).isEqualTo(200);
        assertThat(status(HttpMethod.PUT,"/api/v1/staff/"+reportId,staff,action)).isEqualTo(409);
        assertThat(postService.getUserPosts(a.userId(),b.userId())).isEmpty();
        var ticket=http.exchange("/api/v1/pqrs",HttpMethod.POST,new HttpEntity<>(Map.of("tipo","queja","asunto","Caso","descripcion","Detalle"),headers(a.token())),Map.class).getBody();
        String id=ticket.get("id").toString(),path="/api/v1/pqrs/"+id;
        assertThat(status(HttpMethod.GET,"/api/v1/notifications",staff,null)).isEqualTo(200);
        assertThat(count("SELECT COUNT(*) FROM notificaciones_empleado WHERE empleado_id=? AND tipo='nueva_pqrs'",mod.getId())).isPositive();
        assertThat(status(HttpMethod.GET,"/api/v1/pqrs?userId="+a.userId(),b.token(),null)).isEqualTo(403);
        assertThat(status(HttpMethod.PUT,path,staff,Map.of("estado","cerrada"))).isEqualTo(409);
        for(String state:List.of("en_gestion","resuelta","cerrada"))
            assertThat(status(HttpMethod.PUT,path,staff,Map.of("estado",state,"respuesta","Gestión"))).isEqualTo(200);
        assertThat(http.exchange(path+"/history",HttpMethod.GET,new HttpEntity<>(headers(b.token())),String.class).getBody()).isEqualTo("[]");
        assertThat(count("SELECT COUNT(*) FROM historial_pqrs WHERE pqrs_id=?",id)).isEqualTo(4);
        assertThat(status(HttpMethod.PUT,"/api/v1/personnel/"+mod.getId(),admin,Map.of("name","Empleado demo","active",false))).isEqualTo(200);
        assertThat(currentUser(staff).getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
    }

    @Test
    void privateRequestsAreAtomicAndInboxIsScoped() throws Exception {
        var owner=registerAndVerify("inboxOwn","foodie");
        var viewer=registerAndVerify("inboxPeer","foodie");
        String profile="/api/v1/users/"+owner.userId();
        String follow="/api/v1/follows/"+owner.userId();
        String notices="/api/v1/notifications";
        String requests="SELECT COUNT(*) FROM solicitudes_seguimiento WHERE destino=?";
        assertThat(status(HttpMethod.PUT,profile,owner.token(),Map.of("privateAccount",true))).isIn(200,204);
        assertThat(runTogether(()->status(HttpMethod.POST,follow,viewer.token(),null),
                ()->status(HttpMethod.POST,follow,viewer.token(),null))).containsExactly(200,200);
        assertThat(count(requests,owner.userId())).isOne();
        assertThat(count("SELECT COUNT(*) FROM notificaciones_cliente WHERE tipo='seguidor' AND cliente_id=?",owner.userId())).isOne();
        assertThat(status(HttpMethod.PUT,notices+"/read-all",viewer.token(),null)).isEqualTo(200);
        assertThat(count("SELECT COUNT(*) FROM notificaciones_cliente WHERE leida=0 AND cliente_id=?",owner.userId())).isPositive();
        assertThat(status(HttpMethod.PUT,notices+"/read-all",owner.token(),null)).isEqualTo(200);
        assertThat(count("SELECT COUNT(*) FROM notificaciones_cliente WHERE leida=0 AND cliente_id=?",owner.userId())).isZero();
        assertThat(status(HttpMethod.DELETE,follow,viewer.token(),null)).isIn(200,204);
        assertThat(count(requests,owner.userId())).isZero();
        assertThat(status(HttpMethod.POST,follow,viewer.token(),null)).isEqualTo(200);
        assertThat(status(HttpMethod.PUT,profile,owner.token(),Map.of("privateAccount",false))).isIn(200,204);
        assertThat(count(requests,owner.userId())).isZero();
        assertThat(count("SELECT COUNT(*) FROM seguidores WHERE seguido_id=?",owner.userId())).isZero();
        assertThat(status(HttpMethod.POST,follow,viewer.token(),null)).isEqualTo(200);
        assertThat(status(HttpMethod.PUT,profile,owner.token(),Map.of("privateAccount",true))).isIn(200,204);
        assertThat(count("SELECT COUNT(*) FROM seguidores WHERE seguido_id=?",owner.userId())).isOne();
    }

    @Test
    void v8ChannelsAreScopedTransactionalAndRevocable(){
        var actor=registerAndVerify("v8user","foodie");
        var peer=registerAndVerify("v8peer","foodie");
        String route="/api/v1/inbox/preferences";
        String device="/api/v1/inbox/devices/"+UUID.randomUUID();
        String token=UUID.randomUUID().toString();
        assertThat(status(HttpMethod.PUT,route,actor.token(),Map.of("type","OTP","channel","email","enabled",false))).isEqualTo(400);
        assertThat(status(HttpMethod.PUT,route,actor.token(),Map.of("type","seguidor","channel","push","enabled",true))).isEqualTo(200);
        assertThat(status(HttpMethod.GET,route,actor.token(),null)).isEqualTo(200);
        assertThat(status(HttpMethod.PUT,device,actor.token(),Map.of("token",token))).isEqualTo(200);
        assertThat(status(HttpMethod.PUT,device,peer.token(),Map.of("token",UUID.randomUUID().toString()))).isEqualTo(409);
        String active="SELECT COUNT(*) FROM dispositivos_push WHERE cliente_id=? AND baja IS NULL AND cifrado IS NOT NULL AND huella IS NOT NULL";
        assertThat(count(active,actor.userId())).isOne();
        String query="SELECT COUNT(*) FROM entregas_aviso e JOIN notificaciones_cliente n ON n.id=e.aviso_cliente WHERE n.cliente_id=?";
        transaction.executeWithoutResult(tx->{
            jdbc.update("INSERT INTO notificaciones_cliente(id,cliente_id,tipo,titulo,canal) VALUES(UUID(),?,'seguidor','test','in_app')",actor.userId());
            assertThat(count(query,actor.userId())).isOne();
            tx.setRollbackOnly();
        });
        assertThat(count(query,actor.userId())).isZero();
        String follow="/api/v1/follows/"+actor.userId();
        assertThat(status(HttpMethod.POST,follow,peer.token(),null)).isEqualTo(200);
        assertThat(status(HttpMethod.POST,follow,peer.token(),null)).isEqualTo(200);
        assertThat(count(query,actor.userId())).isOne();
        var transport=org.mockito.Mockito.mock(co.edu.umb.foodies.backend.service.NoticeOutbox.Transport.class);
        org.mockito.Mockito.when(transport.supports("push")).thenReturn(true);
        var result=co.edu.umb.foodies.backend.service.DeliveryEvents.Result.RETRYABLE;
        org.mockito.Mockito.when(transport.send(org.mockito.ArgumentMatchers.any())).thenReturn(result,co.edu.umb.foodies.backend.service.DeliveryEvents.Result.INVALID_DEVICE);
        var worker=new co.edu.umb.foodies.backend.service.NoticeOutbox(jdbc,transaction,java.util.List.of(transport));
        jdbc.update("UPDATE entregas_aviso SET siguiente=NOW()+INTERVAL 1 HOUR WHERE canal='email'");
        worker.drain();
        assertThat(count(query+" AND e.intentos=1 AND e.estado='pendiente'",actor.userId())).isOne();
        jdbc.update("UPDATE entregas_aviso e JOIN notificaciones_cliente n ON n.id=e.aviso_cliente SET siguiente=NOW() WHERE n.cliente_id=?",actor.userId());
        worker.drain();
        assertThat(count(query+" AND e.intentos=2 AND e.estado='cancelada'",actor.userId())).isOne();
        assertThat(count(active,actor.userId())).isZero();
        assertThat(status(HttpMethod.PUT,device,actor.token(),Map.of("token",UUID.randomUUID().toString()))).isEqualTo(200);
        authService.logout(actor.token());
        assertThat(count(active,actor.userId())).isZero();
        worker.expire();
    }

    @Test
    void aLikeReachesTheRegisteredPhoneOnceAndStopsAfterLogout() throws Exception {
        var author=registerAndVerify("pushown","foodie");
        var fan=registerAndVerify("pushfan","foodie");
        var other=registerAndVerify("pushoth","foodie");
        String installation=UUID.randomUUID().toString();
        String token="equipo-sintetico-"+UUID.randomUUID();
        assertThat(status(HttpMethod.PUT,"/api/v1/inbox/devices/"+installation,author.token(),Map.of("token",token))).isEqualTo(200);
        String post=postService.createPost(PostDTO.builder().content("Muy rico").build(),author.userId()).getId();
        String pushes="SELECT COUNT(*) FROM entregas_aviso e JOIN notificaciones_cliente n ON n.id=e.aviso_cliente WHERE n.cliente_id=? AND e.canal='push'";
        assertThat(count(pushes,author.userId())).isZero();
        assertThat(status(HttpMethod.POST,"/api/v1/posts/"+post+"/like",fan.token(),null)).isEqualTo(200);
        assertThat(count(pushes+" AND n.tipo='like'",author.userId())).isOne();

        var fcm=mock(co.edu.umb.foodies.backend.service.FcmClient.class);
        when(fcm.ready()).thenReturn(true);
        when(fcm.send(any(),any(),any(),any())).thenReturn(co.edu.umb.foodies.backend.service.DeliveryEvents.Result.ACCEPTED);
        var worker=new co.edu.umb.foodies.backend.service.NoticeOutbox(jdbc,transaction,
            List.of(new co.edu.umb.foodies.backend.service.PushTransport(jdbc,pushCipher,fcm)));
        jdbc.update("UPDATE entregas_aviso SET siguiente=IF(aviso_cliente IN (SELECT id FROM notificaciones_cliente WHERE cliente_id=?),NOW(6),NOW()+INTERVAL 1 HOUR) WHERE estado='pendiente'",author.userId());
        worker.drain();
        worker.drain();
        org.mockito.Mockito.verify(fcm,times(1)).send(token,"Nueva actividad en publicaciones","Abre SavorSync para ver el detalle.",
            Map.of("recurso","post","recurso_id",post));
        assertThat(count(pushes+" AND e.estado='aceptada' AND e.intentos=1",author.userId())).isOne();

        assertThat(status(HttpMethod.POST,"/api/v1/auth/logout",author.token(),null)).isEqualTo(200);
        assertThat(status(HttpMethod.POST,"/api/v1/posts/"+post+"/like",other.token(),null)).isEqualTo(200);
        assertThat(count("SELECT COUNT(*) FROM notificaciones_cliente WHERE cliente_id=? AND tipo='like'",author.userId())).isEqualTo(2);
        assertThat(count(pushes,author.userId())).isOne();
    }

    @Test
    void registeringAPhoneEnablesPushButNeverReactivatesWhatWasTurnedOff(){
        var user=registerAndVerify("pushpref","foodie");
        var fan=registerAndVerify("pushpfan","foodie");
        String settings="/api/v1/inbox/preferences", device="/api/v1/inbox/devices/"+UUID.randomUUID();
        String enabled="SELECT COUNT(*) FROM preferencias_aviso WHERE cliente_id=? AND canal='push' AND habilitada=1";
        assertThat(count(enabled,user.userId())).isZero();
        assertThat(status(HttpMethod.PUT,settings,user.token(),Map.of("type","like","channel","push","enabled",false))).isEqualTo(200);
        assertThat(status(HttpMethod.PUT,device,user.token(),Map.of("token",UUID.randomUUID().toString()))).isEqualTo(200);
        assertThat(jdbc.queryForList("SELECT tipo FROM preferencias_aviso WHERE cliente_id=? AND canal='push' AND habilitada=1",String.class,user.userId()))
            .containsExactlyInAnyOrder("comentario","seguidor","reserva","respuesta_resena","pqrs");

        assertThat(status(HttpMethod.PUT,settings,user.token(),Map.of("type","comentario","channel","push","enabled",false))).isEqualTo(200);
        assertThat(status(HttpMethod.PUT,device,user.token(),Map.of("token",UUID.randomUUID().toString()))).isEqualTo(200);
        assertThat(count(enabled,user.userId())).isEqualTo(4);
        assertThat(count(enabled+" AND tipo IN ('like','comentario')",user.userId())).isZero();

        String post=postService.createPost(PostDTO.builder().content("Sin push").build(),user.userId()).getId();
        assertThat(status(HttpMethod.POST,"/api/v1/posts/"+post+"/like",fan.token(),null)).isEqualTo(200);
        assertThat(count("SELECT COUNT(*) FROM entregas_aviso e JOIN notificaciones_cliente n ON n.id=e.aviso_cliente WHERE n.cliente_id=? AND e.canal='push'",user.userId())).isZero();
    }

    private static final java.time.ZoneId BOGOTA=java.time.ZoneId.of("America/Bogota");

    @Test
    void analyticsCountEachEventOnItsBogotaDay() throws Exception {
        // El resultado no depende de la zona de la JVM ni de la del servidor MySQL.
        assertThat(java.util.TimeZone.getDefault().getID()).isEqualTo("UTC");
        assertThat(jdbc.queryForObject("SELECT @@session.time_zone",String.class)).isEqualTo("+00:00");

        var owner=restaurantOwner("nightOwn");
        var first=registerAndVerify("nightOne","foodie");
        var second=registerAndVerify("nightTwo","foodie");
        String id=venue(owner,"activo");
        String category=jdbc.queryForObject("SELECT categoria FROM restaurantes WHERE id=?",String.class,id);
        var night=java.time.LocalDate.now(BOGOTA).minusDays(3);
        var next=night.plusDays(1);
        String late=next+" 02:00:00", early=next+" 05:30:00"; // UTC: 9:00 p. m. y 12:30 a. m. en Bogotá.
        var fans=List.of(first,second);
        var times=List.of(late,early);
        for(int i=0;i<2;i++){
            String fan=fans.get(i).userId(), at=times.get(i);
            String post=postService.createPost(PostDTO.builder().content("Cena").rating(4.0).restaurantId(id).build(),fan).getId();
            jdbc.update("INSERT INTO likes(cliente_id,publicacion_id,created_at) VALUES(?,?,?)",fan,post,at);
            jdbc.update("INSERT INTO comentarios(id,publicacion_id,cliente_id,contenido,estado,created_at) VALUES(UUID(),?,?,'Rico','activo',?)",post,fan,at);
            jdbc.update("UPDATE publicaciones SET created_at=? WHERE id=?",at,post);
            jdbc.update("INSERT INTO cliente_restaurante_favorito(cliente_id,restaurante_id,created_at) VALUES(?,?,?)",fan,id,at);
            // La cita es hora local y no se convierte: la segunda sigue siendo del día siguiente a las 23:30.
            jdbc.update("INSERT INTO reservas(id,restaurante_id,cliente_id,num_personas,fecha_reserva,hora_reserva,estado,created_at) VALUES(UUID(),?,?,2,?,'23:30','pendiente',?)",id,fan,night.plusDays(i),at);
        }
        // Tres propietarios distintos con la misma actividad nocturna forman la comparación del grupo.
        for(int i=0;i<3;i++){
            String rid=venue(restaurantOwner("nightPeer"+i),"activo");
            jdbc.update("UPDATE restaurantes SET categoria=? WHERE id=?",category,rid);
            String post=postService.createPost(PostDTO.builder().content("Vecino").rating(3.0).restaurantId(rid).build(),first.userId()).getId();
            jdbc.update("UPDATE publicaciones SET created_at=? WHERE id=?",late,post);
            jdbc.update("INSERT INTO likes(cliente_id,publicacion_id,created_at) VALUES(?,?,?)",second.userId(),post,late);
            jdbc.update("INSERT INTO comentarios(id,publicacion_id,cliente_id,contenido,estado,created_at) VALUES(UUID(),?,?,'Rico','activo',?)",post,second.userId(),late);
        }
        String base="/api/v1/business/"+id;
        for(var day:List.of(night,next)){
            var data=read(base+"/analytics?from="+day+"&to="+day,owner.token());
            for(String key:List.of("likes","comentarios","resenas","favoritos","reservas"))
                assertThat(((Map)data.get("current")).get(key).toString()).as("%s del %s",key,day).isEqualTo("1");
            assertThat((List<?>)data.get("trend")).singleElement()
                .satisfies(row->assertThat(((Map)row).get("dia").toString()).startsWith(day.toString()));
            assertThat((List<?>)data.get("bookings")).singleElement()
                .satisfies(row->assertThat(((Map)row).get("dia").toString()).startsWith(day.toString()));
            boolean same=day.equals(night);
            var peers=(Map)data.get("peers");
            assertThat(((Number)peers.get("resenas")).doubleValue()).isEqualTo(same?1:0);
            assertThat(((Number)peers.get("interacciones")).doubleValue()).isEqualTo(same?2:0);
        }
        assertThat(((Map)read(base+"/analytics?from="+night.minusDays(1)+"&to="+night.minusDays(1),owner.token()).get("current")).get("likes").toString()).isEqualTo("0");

        // PDF, Excel e informe programado muestran la misma fila de ese día.
        String shown=java.time.format.DateTimeFormatter.ofPattern("dd/MM/uuuu").format(night);
        String url=base+"/export?from="+night.minusDays(6)+"&to="+night+"&format=";
        assertThat(rowsOf(download(url+"pdf",owner.token()),shown)).isEqualTo(4);
        try(var zip=new java.util.zip.ZipInputStream(new java.io.ByteArrayInputStream(download(url+"xlsx",owner.token())))){
            java.util.zip.ZipEntry entry;
            int sheets=0;
            while((entry=zip.getNextEntry())!=null){
                String xml=new String(zip.readAllBytes(),java.nio.charset.StandardCharsets.UTF_8);
                if(entry.getName().startsWith("xl/worksheets")&&xml.contains("<t>"+shown+"</t>"))sheets++;
            }
            assertThat(sheets).isEqualTo(4);
        }
        assertThat(status(HttpMethod.PUT,base+"/schedule?frequency=semanal",owner.token(),null)).isEqualTo(200);
        jdbc.update("UPDATE informes_programados SET siguiente=? WHERE restaurante_id=?",next,id);
        analytics.generate(next);
        assertThat(rowsOf(download(url+"pdf&archive=true",owner.token()),shown)).isEqualTo(4);

        assertThat(status(HttpMethod.POST,"/api/v1/restaurants/"+id+"/visit",first.token(),null)).isEqualTo(204);
        assertThat(count("SELECT COUNT(*) FROM analiticas_restaurante WHERE restaurante_id=? AND fecha=?",id,java.time.LocalDate.now(BOGOTA))).isOne();
    }

    /** Filas de tabla del PDF que empiezan por esa fecha: visitas, citas, interacciones y calificaciones. */
    private static int rowsOf(byte[] pdf,String day){
        return new String(pdf,java.nio.charset.StandardCharsets.ISO_8859_1).split(java.util.regex.Pattern.quote("Td ("+day+") Tj"),-1).length-1;
    }

    private byte[] download(String route,String token){
        var response=http.exchange(route,HttpMethod.GET,new HttpEntity<>(headers(token)),byte[].class);
        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);
        return response.getBody();
    }

    private Map<String,Object> legalBody(String owner){
        return Map.of("businessName","Sabores de Prueba SAS","taxId","900.123.456-7","documentUrl",recordAsset(owner,"legal"));
    }

    private String venue(RegisteredUser owner,String state){
        String id=UUID.randomUUID().toString();
        jdbc.update("INSERT INTO restaurantes(id,owner_id,nombre,direccion,ciudad,categoria,estado) VALUES(?,?,?,'Calle','Demo',?,?)",
            id,owner.userId(),"Local "+id.substring(0,8),"cat"+id.substring(0,8),state);
        return id;
    }

    private Map read(String route,String token){
        var response=http.exchange(route,HttpMethod.GET,new HttpEntity<>(headers(token)),Map.class);
        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);
        return response.getBody();
    }

    @Test
    void retriedPublicationReturnsTheSamePostWithoutRepeatingNotices() throws Exception {
        var author=registerAndVerify("dupAuthor","foodie");
        var other=registerAndVerify("dupOther","foodie");
        assertThat(status(HttpMethod.POST,"/api/v1/follows/"+author.userId(),other.token(),null)).isEqualTo(200);
        var owner=restaurantOwner("dupOwner");
        String id=venue(owner,"activo"),attempt=UUID.randomUUID().toString();
        var body=Map.of("id",attempt,"content","Un solo intento","rating",4,"restaurantId",id,
            "imageUrls",List.of(recordAsset(author.userId(),"retry")));
        assertThat(runTogether(()->status(HttpMethod.POST,"/api/v1/posts",author.token(),body),
            ()->status(HttpMethod.POST,"/api/v1/posts",author.token(),body))).containsExactly(201,201);
        var again=http.exchange("/api/v1/posts",HttpMethod.POST,new HttpEntity<>(body,headers(author.token())),PostDTO.class).getBody();
        assertThat(again.getId()).isEqualTo(attempt);
        assertThat(again.getContent()).isEqualTo("Un solo intento");
        assertThat(again.getImageUrls()).hasSize(1);
        assertThat(count("SELECT COUNT(*) FROM publicaciones WHERE cliente_id=?",author.userId())).isOne();
        String notices="SELECT COUNT(*) FROM notificaciones_cliente WHERE recurso='post' AND recurso_id=? AND cliente_id=?";
        assertThat(count(notices,attempt,owner.userId())).isOne();
        assertThat(count(notices,attempt,other.userId())).isOne();
        var stolen=Map.of("id",attempt,"content","Ajeno");
        assertThat(status(HttpMethod.POST,"/api/v1/posts",other.token(),stolen)).isEqualTo(409);
        assertThat(jdbc.queryForObject("SELECT contenido FROM publicaciones WHERE id=?",String.class,attempt)).isEqualTo("Un solo intento");
        assertThat(status(HttpMethod.POST,"/api/v1/posts",author.token(),Map.of("id","1-1-1-1-1","content","Mal"))).isEqualTo(400);
        String shared=UUID.randomUUID().toString();
        var race=Map.of("id",shared,"content","Carrera");
        assertThat(runTogether(()->status(HttpMethod.POST,"/api/v1/posts",author.token(),race),
            ()->status(HttpMethod.POST,"/api/v1/posts",other.token(),race))).containsExactlyInAnyOrder(201,409);
        assertThat(status(HttpMethod.DELETE,"/api/v1/posts/"+attempt,author.token(),null)).isIn(200,204);
        assertThat(status(HttpMethod.POST,"/api/v1/posts",author.token(),body)).isEqualTo(409);
    }

    @Test
    void monthlyReportsAreContiguousAtTheEndOfTheMonth(){
        for(int day:new int[]{28,29,30,31}){
            var owner=restaurantOwner("month"+day);
            String id=venue(owner,"activo");
            assertThat(status(HttpMethod.PUT,"/api/v1/business/"+id+"/schedule?frequency=mensual",owner.token(),null)).isEqualTo(200);
            jdbc.update("UPDATE informes_programados SET siguiente=? WHERE restaurante_id=?",java.time.LocalDate.of(2027,1,day),id);
            for(int i=0;i<15;i++)analytics.generate(java.time.LocalDate.of(2028,3,31));
            var rows=jdbc.queryForList("SELECT CAST(desde AS CHAR) a,CAST(hasta AS CHAR) b FROM informes_generados WHERE restaurante_id=? ORDER BY desde",id);
            assertThat(rows).as("día %d",day).hasSize(15);
            for(int i=0;i<rows.size();i++){
                var from=java.time.LocalDate.parse(rows.get(i).get("a").toString());
                assertThat(from.getDayOfMonth()).isEqualTo(Math.min(day,from.lengthOfMonth()));
                if(i>0)assertThat(from).isEqualTo(java.time.LocalDate.parse(rows.get(i-1).get("b").toString()).plusDays(1));
            }
            assertThat(rows.get(0).get("a")).isEqualTo("2026-12-"+day);
            assertThat(count("SELECT COUNT(*) FROM informes_programados WHERE restaurante_id=? AND siguiente=?",id,
                java.time.LocalDate.of(2028,4,Math.min(day,30)))).isOne();
        }
    }

    @Test
    void threeDistinctReportersHoldThePostOnceAndApprovalRestoresIt() throws Exception {
        var author=registerAndVerify("heldAuthor","foodie");
        var people=new java.util.ArrayList<RegisteredUser>();
        for(int i=0;i<4;i++)people.add(registerAndVerify("heldObs"+i,"foodie"));
        var moderator=createEmployee("moderador",true);
        String staff=login(moderator.getEmail());
        String post=postService.createPost(PostDTO.builder().content("Contenido reportado").build(),author.userId()).getId();
        var body=Map.of("type","publicacion","id",post,"reason","spam");
        String held="SELECT COUNT(*) FROM publicaciones WHERE id=? AND estado='en_revision'";
        String notices="SELECT COUNT(*) FROM notificaciones_empleado n JOIN reportes_contenido r ON r.id=n.recurso_id WHERE n.tipo='publicacion_revision' AND n.empleado_id=? AND r.contenido_id=?";
        for(int i=0;i<3;i++)assertThat(status(HttpMethod.POST,"/api/v1/reports",people.get(0).token(),body)).isEqualTo(201);
        assertThat(count(held,post)).isZero();
        assertThat(count(notices,moderator.getId(),post)).isZero();
        assertThat(http.getForObject("/api/v1/posts",String.class)).contains(post);
        assertThat(runTogether(()->status(HttpMethod.POST,"/api/v1/reports",people.get(1).token(),body),
            ()->status(HttpMethod.POST,"/api/v1/reports",people.get(2).token(),body))).containsExactly(201,201);
        assertThat(count(held,post)).isOne();
        assertThat(http.getForObject("/api/v1/posts",String.class)).doesNotContain(post);
        assertThat(status(HttpMethod.POST,"/api/v1/reports",people.get(3).token(),body)).isEqualTo(404);
        assertThat(count(notices,moderator.getId(),post)).isOne();
        assertThat(count("""
            SELECT COUNT(*) FROM entregas_aviso e JOIN notificaciones_empleado n ON n.id=e.aviso_empleado
            JOIN reportes_contenido r ON r.id=n.recurso_id WHERE e.canal='email' AND n.empleado_id=? AND r.contenido_id=?
            """,moderator.getId(),post)).isOne();
        String report=jdbc.queryForObject("SELECT id FROM reportes_contenido WHERE contenido_id=? ORDER BY id LIMIT 1",String.class,post);
        assertThat(status(HttpMethod.PUT,"/api/v1/staff/"+report,staff,Map.of("action","aprobado","note","Cumple las normas"))).isEqualTo(200);
        assertThat(http.getForObject("/api/v1/posts",String.class)).contains(post);
        assertThat(count("SELECT COUNT(*) FROM reportes_contenido WHERE contenido_id=? AND estado<>'resuelto'",post)).isZero();
        assertThat(count("SELECT COUNT(*) FROM acciones_moderacion a JOIN reportes_contenido r ON r.id=a.reporte_id WHERE r.contenido_id=?",post)).isEqualTo(5);
        assertThat(status(HttpMethod.POST,"/api/v1/reports",people.get(3).token(),body)).isEqualTo(201);
        assertThat(count(held,post)).isZero();
    }

    @Test
    void newAccountsReceiveEmailByDefaultAndCanTurnItOff() throws Exception {
        var client=registerAndVerify("mailown","foodie");
        String rows="SELECT COUNT(*) FROM preferencias_aviso WHERE cliente_id=? AND canal='email' AND habilitada=1";
        assertThat(count(rows,client.userId())).isEqualTo(5);
        assertThat(count(rows+" AND tipo IN ('like','comentario','seguidor','promocion')",client.userId())).isZero();
        var staff=createEmployee("moderador",true);
        assertThat(count("SELECT COUNT(*) FROM preferencias_aviso WHERE empleado_id=? AND canal='email' AND tipo='publicacion_revision' AND habilitada=1",staff.getId())).isOne();

        var brevo=mock(co.edu.umb.foodies.backend.service.BrevoSecurityEmailProvider.class);
        var sent=new java.util.ArrayList<co.edu.umb.foodies.backend.service.SecurityEmailEvent>();
        when(brevo.send(any())).thenAnswer(call->{
            sent.add(call.getArgument(0));
            return co.edu.umb.foodies.backend.service.SecurityEmailProvider.Delivery.ACCEPTED;
        });
        var worker=new co.edu.umb.foodies.backend.service.NoticeOutbox(jdbc,transaction,
            List.of(new co.edu.umb.foodies.backend.service.NoticeEmailTransport(jdbc,brevo)));
        String mine="UPDATE entregas_aviso SET siguiente=IF(aviso_cliente IN (SELECT id FROM notificaciones_cliente WHERE cliente_id=?),NOW(6),NOW()+INTERVAL 1 HOUR) WHERE estado='pendiente'";
        Runnable deliver=()->{jdbc.update(mine,client.userId());worker.drain();};

        var ticket=http.exchange("/api/v1/pqrs",HttpMethod.POST,new HttpEntity<>(Map.of("tipo","queja","asunto","Correo","descripcion","Detalle"),
            headers(client.token())),Map.class).getBody();
        deliver.run();
        assertThat(sent).singleElement().satisfies(mail->{
            assertThat(mail.recipient()).isEqualTo(client.email());
            assertThat(mail.text()).contains("Radicado: "+ticket.get("id"),"Estado: recibida");
        });
        sent.clear();

        var owner=restaurantOwner("mailVenue");
        String id=venue(owner,"activo");
        var booking=http.exchange("/api/v1/reservations",HttpMethod.POST,new HttpEntity<>(Map.of("restaurantId",id,"numPersonas",2,
            "fechaReserva",java.time.LocalDate.now().plusDays(3).toString(),"horaReserva","12:00:00"),headers(client.token())),Map.class).getBody();
        assertThat(status(HttpMethod.PUT,"/api/v1/reservations/"+booking.get("id"),owner.token(),Map.of("estado","confirmada","status","confirmada"))).isEqualTo(200);
        String post=postService.createPost(PostDTO.builder().content("Muy bien").restaurantId(id).build(),client.userId()).getId();
        assertThat(status(HttpMethod.PUT,"/api/v1/business/"+id+"/reviews/"+post,owner.token(),Map.of("text","Gracias"))).isEqualTo(200);
        assertThat(status(HttpMethod.POST,"/api/v1/business/"+id+"/team",owner.token(),
            Map.of("username",client.username(),"job","Anfitrión","permission","agenda"))).isIn(200,201);
        jdbc.update("INSERT INTO notificaciones_cliente(id,cliente_id,tipo,titulo,canal,recurso,recurso_id) VALUES(UUID(),?,'moderacion','Aviso','in_app','moderation',UUID())",client.userId());
        deliver.run();
        assertThat(sent).extracting(mail->mail.subject()).containsExactlyInAnyOrder("Actualización de reserva",
            "Un restaurante respondió tu reseña","Novedad de equipo e invitaciones","Aviso de moderación");
        assertThat(sent).filteredOn(mail->mail.subject().equals("Actualización de reserva")).singleElement()
            .satisfies(mail->assertThat(mail.text()).contains("Estado: confirmada","12:00"));
        sent.clear();

        assertThat(status(HttpMethod.PUT,"/api/v1/inbox/preferences",client.token(),Map.of("type","pqrs","channel","email","enabled",false))).isEqualTo(200);
        assertThat(status(HttpMethod.POST,"/api/v1/pqrs",client.token(),Map.of("tipo","queja","asunto","Sin correo","descripcion","Detalle"))).isEqualTo(201);
        deliver.run();
        assertThat(sent).isEmpty();
    }

    @Test
    void legalRecordIsRequiredPrivateAndLockedAfterApproval(){
        var owner=restaurantOwner("legalOwn");
        var stranger=restaurantOwner("legalOther");
        var foodie=registerAndVerify("legalFood","foodie");
        var moderator=createEmployee("moderador",true);
        String staff=login(moderator.getEmail()),id=venue(owner,"pendiente");
        String route="/api/v1/business/"+id+"/legal",approval="/api/v1/restaurants/"+id+"/status";
        assertThat(read(route,owner.token())).isEmpty();
        var rejected=http.exchange(approval,HttpMethod.PUT,new HttpEntity<>(Map.of("status","activo"),headers(staff)),Map.class);
        assertThat(rejected.getStatusCode().value()).isEqualTo(409);
        assertThat(rejected.getBody().get("message").toString()).contains("documentación legal");
        var body=legalBody(owner.userId());
        assertThat(status(HttpMethod.PUT,route,stranger.token(),body)).isEqualTo(403);
        assertThat(status(HttpMethod.GET,route,foodie.token(),null)).isEqualTo(403);
        for(var bad:List.of(Map.of("businessName"," "),Map.of("taxId","ABC"),Map.of("documentUrl",""))){
            var wrong=new java.util.HashMap<String,Object>(body);
            wrong.putAll(bad);
            assertThat(status(HttpMethod.PUT,route,owner.token(),wrong)).isEqualTo(400);
        }
        assertThat(status(HttpMethod.PUT,route,owner.token(),legalBody(stranger.userId()))).isEqualTo(403);
        assertThat(status(HttpMethod.PUT,route,owner.token(),body)).isEqualTo(200);
        assertThat(read(route,owner.token())).containsEntry("taxId","900123456-7");
        assertThat(status(HttpMethod.GET,route,stranger.token(),null)).isEqualTo(403);
        assertThat(status(HttpMethod.GET,"/api/v1/staff/venues",owner.token(),null)).isEqualTo(403);
        assertThat(http.exchange("/api/v1/staff/venues",HttpMethod.GET,new HttpEntity<>(headers(staff)),String.class).getBody())
            .contains("900123456-7",body.get("documentUrl").toString());
        assertThat(status(HttpMethod.PUT,approval,staff,Map.of("status","activo"))).isEqualTo(200);
        assertThat(count("SELECT COUNT(*) FROM notificaciones_cliente WHERE cliente_id=? AND recurso='approval' AND tipo='moderacion' AND titulo='Establecimiento aprobado' AND mensaje=CONCAT((SELECT nombre FROM restaurantes WHERE id=recurso_id),' ya está publicado y puede recibir reservas.')",owner.userId())).isOne();
        assertThat(count("SELECT COUNT(*) FROM notificaciones_cliente WHERE cliente_id=? AND tipo='promocion'",owner.userId())).isZero();
        for(String open:List.of("/api/v1/restaurants","/api/v1/restaurants/"+id,"/api/v1/restaurants/"+id+"/details"))
            assertThat(http.getForObject(open,String.class)).doesNotContain("900123456-7","Sabores de Prueba",body.get("documentUrl").toString());
        assertThat(status(HttpMethod.PUT,route,owner.token(),legalBody(owner.userId()))).isEqualTo(409);
    }

    @Test
    void dishInterestCountsOncePerPersonAndDayWithoutTheOwner() throws Exception {
        var owner=restaurantOwner("dishOwn");
        var a=registerAndVerify("dishA","foodie");
        var b=registerAndVerify("dishB","foodie");
        String id=venue(owner,"activo"),menu="/api/v1/restaurants/"+id+"/menu";
        var day=java.time.LocalDate.now(java.time.ZoneId.of("America/Bogota"));
        String report="/api/v1/business/"+id+"/analytics?from="+day+"&to="+day;
        assertThat((List<?>)read(report,owner.token()).get("dishes")).isEmpty();
        assertThat((Map<String,Object>)read(report,owner.token()).get("sample"))
            .containsEntry("people",0).containsEntry("owners",0).containsEntry("peopleNeeded",5).containsEntry("ownersNeeded",3);
        for(String name:List.of("Ajiaco","Bandeja"))
            assertThat(status(HttpMethod.POST,menu,owner.token(),Map.of("name",name,"price",20000,"category","Fuertes"))).isEqualTo(201);
        String first=jdbc.queryForObject("SELECT id FROM menu_restaurante WHERE restaurante_id=? AND nombre='Ajiaco'",String.class,id);
        String second=jdbc.queryForObject("SELECT id FROM menu_restaurante WHERE restaurante_id=? AND nombre='Bandeja'",String.class,id);
        assertThat(runTogether(()->status(HttpMethod.POST,menu+"/"+second+"/view",a.token(),null),
            ()->status(HttpMethod.POST,menu+"/"+second+"/view",a.token(),null))).containsExactly(204,204);
        assertThat(status(HttpMethod.POST,menu+"/"+second+"/view",b.token(),null)).isEqualTo(204);
        assertThat(status(HttpMethod.POST,menu+"/"+first+"/view",a.token(),null)).isEqualTo(204);
        assertThat(status(HttpMethod.POST,menu+"/"+first+"/view",owner.token(),null)).isEqualTo(403);
        assertThat(status(HttpMethod.POST,menu+"/"+first+"/view",null,null)).isEqualTo(401);
        assertThat(status(HttpMethod.POST,"/api/v1/restaurants/"+venue(owner,"activo")+"/menu/"+first+"/view",a.token(),null)).isEqualTo(404);
        var dishes=(List<Map<String,Object>>)read(report,owner.token()).get("dishes");
        assertThat(dishes).extracting(row->row.get("nombre")+":"+row.get("aperturas")).containsExactly("Bandeja:2","Ajiaco:1");
        jdbc.update("UPDATE intereses_plato SET dia=dia-INTERVAL 1 DAY WHERE plato_id=? AND cliente_id=?",second,a.userId());
        assertThat(status(HttpMethod.POST,menu+"/"+second+"/view",a.token(),null)).isEqualTo(204);
        assertThat(count("SELECT COUNT(*) FROM intereses_plato WHERE plato_id=?",second)).isEqualTo(3);
        assertThat(status(HttpMethod.DELETE,menu+"/"+second,owner.token(),null)).isEqualTo(204);
        assertThat(count("SELECT COUNT(*) FROM intereses_plato WHERE plato_id=?",second)).isZero();
    }

    private int status(HttpMethod method, String route, String token, Object body) {
        return http.exchange(route, method, new HttpEntity<>(body, headers(token)), String.class).getStatusCode().value();
    }

    private static final String RECOVERY_SUBJECT = "Recuperación de contraseña de restaurante";
    private static final String RECOVERY_CASES = "SELECT COUNT(*) FROM pqrs WHERE cliente_id=? AND asunto='" + RECOVERY_SUBJECT + "'";

    private ResponseEntity<String> forgot(String email) {
        return http.postForEntity("/api/v1/auth/forgot-password", Map.of("email", email), String.class);
    }

    private List<SimpleMailMessage> mailsTo(String email) {
        ArgumentCaptor<SimpleMailMessage> captor = ArgumentCaptor.forClass(SimpleMailMessage.class);
        org.mockito.Mockito.verify(mailSender, org.mockito.Mockito.atLeast(0)).send(captor.capture());
        return captor.getAllValues().stream().filter(mail -> email.equalsIgnoreCase(mail.getTo()[0])).toList();
    }

    private int resetTo(String email, String code, String password) {
        return status(HttpMethod.POST, "/api/v1/auth/reset-password", null,
                Map.of("email", email, "code", code, "newPassword", password));
    }

    private String pendingRecovery(RegisteredUser owner) {
        return jdbc.queryForObject("SELECT id FROM pqrs WHERE cliente_id=? AND asunto=? AND estado='recibida'",
                String.class, owner.userId(), RECOVERY_SUBJECT);
    }

    private static String decision(String id, String action) {
        return "/api/v1/auth/restaurant-recovery/requests/" + id + "/" + action;
    }

    @Test
    void recoveryAnswersAreIdenticalAndOnlyTheOwnerWaitsForApproval() {
        var owner = restaurantOwner("recOwner");
        var foodie = registerAndVerify("recFoodie", "foodie");
        var moderator = createEmployee("moderador", true);
        var admin = createEmployee("admin_sistema", true);
        int ownerMails = mailsTo(owner.email()).size(), foodieMails = mailsTo(foodie.email()).size();

        var bodies = new java.util.HashSet<String>();
        for (String email : List.of(owner.email(), foodie.email(), moderator.getEmail(), admin.getEmail(),
                unique("nadie") + "@example.test")) {
            var response = forgot(email);
            assertThat(response.getStatusCode()).isEqualTo(HttpStatus.ACCEPTED);
            bodies.add(response.getBody());
        }
        assertThat(bodies).containsExactly("{\"message\":\"Si el correo corresponde a una cuenta, te enviaremos un código. "
                + "Las cuentas de restaurante requieren antes la aprobación de moderación.\"}");

        assertThat(mailsTo(foodie.email())).hasSize(foodieMails + 1);
        assertThat(resetTo(foodie.email(), extractCode(mailsTo(foodie.email()).get(foodieMails)).code(), "nueva-clave-1")).isEqualTo(200);
        for (Employee employee : List.of(moderator, admin)) {
            assertThat(mailsTo(employee.getEmail())).hasSize(1);
            assertThat(resetTo(employee.getEmail(), extractCode(mailsTo(employee.getEmail()).get(0)).code(), "nueva-clave-1")).isEqualTo(200);
        }
        assertThat(mailsTo(owner.email())).hasSize(ownerMails);
        assertThat(count("SELECT COUNT(*) FROM tokens_recuperacion WHERE identity_id=? AND purpose='PASSWORD_RESET'", owner.userId())).isZero();

        String id = pendingRecovery(owner);
        String notices = "SELECT COUNT(*) FROM notificaciones_empleado WHERE recurso='pqrs' AND recurso_id=?";
        int staff = count("SELECT COUNT(*) FROM empleados WHERE is_active=1 AND email_verified=1");
        assertThat(count(notices, id)).isEqualTo(staff);
        forgot(owner.email());
        forgot(owner.email());
        assertThat(count(RECOVERY_CASES, owner.userId())).isOne();
        assertThat(count(notices, id)).isEqualTo(staff);
        assertThat(count("SELECT COUNT(*) FROM pqrs WHERE cliente_id IN (?)", foodie.userId())).isZero();
        assertThat(jdbc.queryForMap("SELECT tipo,descripcion FROM pqrs WHERE id=?", id)).containsEntry("tipo", "peticion")
                .hasEntrySatisfying("descripcion", text -> assertThat((String) text).contains("@" + owner.username(), owner.email().toLowerCase()));
    }

    @Test
    void approvedRecoverySendsTheCodeOnceAndClosesAfterThePasswordChange() {
        var owner = restaurantOwner("recFlow");
        var foodie = registerAndVerify("recOther", "foodie");
        var moderator = createEmployee("moderador", true);
        String staff = login(moderator.getEmail()), admin = login(createEmployee("admin_sistema", true).getEmail());
        int before = mailsTo(owner.email()).size();
        forgot(owner.email());
        String id = pendingRecovery(owner);

        for (String action : List.of("approve", "reject")) {
            assertThat(status(HttpMethod.POST, decision(id, action), foodie.token(), null)).isEqualTo(403);
            assertThat(status(HttpMethod.POST, decision(id, action), owner.token(), null)).isEqualTo(403);
            assertThat(status(HttpMethod.POST, decision(id, action), null, null)).isEqualTo(401);
        }
        for (String token : List.of(staff, admin))
            assertThat(status(HttpMethod.PUT, "/api/v1/pqrs/" + id, token, Map.of("estado", "en_gestion"))).isEqualTo(409);
        assertThat(status(HttpMethod.POST, "/api/v1/auth/restaurant-admin/requests/" + id + "/approve", admin, null)).isEqualTo(404);
        for (String subject : List.of(RECOVERY_SUBJECT, " RECUPERACION  de contrasena de restaurante. "))
            assertThat(status(HttpMethod.POST, "/api/v1/pqrs", foodie.token(),
                    Map.of("tipo", "peticion", "asunto", subject, "descripcion", "Detalle"))).isEqualTo(400);
        assertThat(mailsTo(owner.email())).hasSize(before);

        // La solicitud esperó dos horas: los 15 minutos cuentan desde la aprobación.
        jdbc.update("UPDATE pqrs SET created_at=NOW()-INTERVAL 2 HOUR WHERE id=?", id);
        var limits = "SELECT COALESCE(SUM(request_count),0) FROM auth_rate_limits";
        int used = count(limits);
        var approved = http.exchange(decision(id, "approve"), HttpMethod.POST, new HttpEntity<>(headers(staff)), String.class);
        assertThat(approved.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(count(limits)).isEqualTo(used);
        assertThat(mailsTo(owner.email())).hasSize(before + 1);
        String first = extractCode(mailsTo(owner.email()).get(before)).code();
        assertThat(approved.getBody()).doesNotContain(first);
        assertThat(http.exchange("/api/v1/pqrs", HttpMethod.GET, new HttpEntity<>(headers(staff)), String.class).getBody())
                .contains(id).doesNotContain("\"" + first + "\"", "es: " + first);
        assertThat(count("""
                SELECT TIMESTAMPDIFF(SECOND,NOW(),expires_at) FROM tokens_recuperacion
                WHERE identity_id=? AND purpose='PASSWORD_RESET' AND consumed_at IS NULL
                """, owner.userId())).isBetween(840, 901);
        assertThat(count("""
                SELECT COUNT(*) FROM pqrs WHERE id=? AND estado='resuelta' AND empleado_id=?
                AND ABS(TIMESTAMPDIFF(SECOND,fecha_gestion,NOW()))<60
                """, id, moderator.getId())).isOne();
        assertThat(count("SELECT COUNT(*) FROM historial_pqrs WHERE pqrs_id=? AND estado='resuelta' AND empleado_id=?", id, moderator.getId())).isOne();
        for (String action : List.of("approve", "reject"))
            assertThat(status(HttpMethod.POST, decision(id, action), admin, null)).isEqualTo(409);
        assertThat(mailsTo(owner.email())).hasSize(before + 1);

        // Código vencido a las 23 horas: el dueño pide otro sin nueva aprobación.
        jdbc.update("UPDATE pqrs SET fecha_gestion=NOW()-INTERVAL 23 HOUR WHERE id=?", id);
        jdbc.update("UPDATE tokens_recuperacion SET expires_at=NOW()-INTERVAL 1 MINUTE WHERE identity_id=? AND purpose='PASSWORD_RESET'", owner.userId());
        assertThat(resetTo(owner.email(), first, "clave-nueva-1")).isEqualTo(400);
        forgot(owner.email());
        assertThat(mailsTo(owner.email())).hasSize(before + 2);
        assertThat(count(RECOVERY_CASES, owner.userId())).isOne();
        String second = extractCode(mailsTo(owner.email()).get(before + 1)).code();
        assertThat(resetTo(owner.email(), second, "clave-nueva-1")).isEqualTo(200);
        assertThat(currentUser(owner.token()).getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
        assertThat(count("SELECT COUNT(*) FROM pqrs WHERE id=? AND estado='cerrada' AND fecha_cierre IS NOT NULL AND empleado_id=?",
                id, moderator.getId())).isOne();

        // La aprobación ya se usó: el siguiente intento vuelve a esperar.
        forgot(owner.email());
        assertThat(mailsTo(owner.email())).hasSize(before + 2);
        assertThat(pendingRecovery(owner)).isNotEqualTo(id);
    }

    @Test
    void recoveryApprovalExpiresAfterOneDay() {
        var owner = restaurantOwner("recExpired");
        String staff = login(createEmployee("moderador", true).getEmail());
        forgot(owner.email());
        String id = pendingRecovery(owner);
        assertThat(status(HttpMethod.POST, decision(id, "approve"), staff, null)).isEqualTo(200);
        int sent = mailsTo(owner.email()).size();
        jdbc.update("UPDATE pqrs SET fecha_gestion=NOW()-INTERVAL 1441 MINUTE WHERE id=?", id);
        forgot(owner.email());
        assertThat(mailsTo(owner.email())).hasSize(sent);
        assertThat(jdbc.queryForObject("SELECT estado FROM pqrs WHERE id=?", String.class, id)).isEqualTo("cerrada");
        assertThat(pendingRecovery(owner)).isNotEqualTo(id);
        assertThat(count(RECOVERY_CASES, owner.userId())).isEqualTo(2);
    }

    @Test
    void rejectedRecoveryTellsTheOwnerAndAllowsANewRequest() {
        var owner = restaurantOwner("recReject");
        var adminAccount = createEmployee("admin_sistema", true);
        String admin = login(adminAccount.getEmail());
        forgot(owner.email());
        String id = pendingRecovery(owner);
        int before = mailsTo(owner.email()).size();
        assertThat(status(HttpMethod.POST, decision(id, "reject"), admin, null)).isEqualTo(200);
        assertThat(mailsTo(owner.email())).hasSize(before + 1);
        assertThat(mailsTo(owner.email()).get(before).getText()).contains("No aprobamos").doesNotContainPattern("[0-9]{6}");
        assertThat(count("SELECT COUNT(*) FROM pqrs WHERE id=? AND estado='cerrada' AND empleado_id=? AND fecha_gestion IS NOT NULL",
                id, adminAccount.getId())).isOne();
        assertThat(status(HttpMethod.POST, decision(id, "approve"), admin, null)).isEqualTo(409);
        assertThat(count("SELECT COUNT(*) FROM tokens_recuperacion WHERE identity_id=? AND purpose='PASSWORD_RESET'", owner.userId())).isZero();

        forgot(owner.email());
        String next = pendingRecovery(owner);
        assertThat(next).isNotEqualTo(id);
        jdbc.update("UPDATE clientes SET is_active=0 WHERE id=?", owner.userId());
        assertThat(status(HttpMethod.POST, decision(next, "approve"), admin, null)).isEqualTo(409);
        assertThat(jdbc.queryForObject("SELECT estado FROM pqrs WHERE id=?", String.class, next)).isEqualTo("recibida");
        assertThat(mailsTo(owner.email())).hasSize(before + 1);
        assertThat(status(HttpMethod.POST, decision(UUID.randomUUID().toString(), "approve"), admin, null)).isEqualTo(404);
    }

    @Test
    void simultaneousRecoveryRequestsAndDecisionsCountOnce() throws Exception {
        String one = login(createEmployee("moderador", true).getEmail()), two = login(createEmployee("admin_sistema", true).getEmail());
        for (String rival : List.of("approve", "reject", "approve", "reject")) {
            var owner = restaurantOwner("recRace");
            java.util.concurrent.Callable<Integer> ask = () -> forgot(owner.email()).getStatusCode().value();
            assertThat(runTogether(ask, ask)).containsExactly(202, 202);
            assertThat(count(RECOVERY_CASES, owner.userId())).isOne();
            String id = pendingRecovery(owner);
            int before = mailsTo(owner.email()).size();
            assertThat(runTogether(() -> status(HttpMethod.POST, decision(id, "approve"), one, null),
                    () -> status(HttpMethod.POST, decision(id, rival), two, null))).containsExactlyInAnyOrder(200, 409);
            assertThat(mailsTo(owner.email())).hasSize(before + 1);
            assertThat(count("SELECT COUNT(*) FROM historial_pqrs WHERE pqrs_id=?", id)).isEqualTo(2);
        }
    }

    private void assertEmployeeCanCompleteVerification(String role) {
        Employee employee = createEmployee(role, false);
        RegistrationResponse challenge = http.postForEntity("/api/v1/auth/email/verification",
                Map.of("email", employee.getEmail(), "password", "V32-safe-test-password"),
                RegistrationResponse.class).getBody();
        assertThat(challenge).isNotNull();
        assertThat(challenge.requestedRole()).isEqualTo("employee");
        AuthResponse verified = verify(challenge.challengeId(), extractCode(lastMail()).code());
        assertThat(verified.getUser().getRole()).isEqualTo(role);
        assertThat(jdbc.queryForObject(
                "select count(*) from sesiones_empleado where empleado_id = ? and activa = true",
                Integer.class, employee.getId())).isEqualTo(1);
    }

    private Employee createEmployee(String role, boolean verified) {
        String username = unique(role);
        Employee employee = Employee.builder()
                .id(UUID.randomUUID().toString())
                .email(username + "@example.test")
                .username(username)
                .password(passwordEncoder.encode("V32-safe-test-password"))
                .fullName("Empleado sintético de pruebas")
                .role(Employee.Role.valueOf(role))
                .isActive(true)
                .emailVerified(verified)
                .build();
        return transaction.execute(ignored -> {
            Employee saved = employees.saveAndFlush(employee);
            identities.register("employee", saved.getId(), saved.getEmail(), saved.getUsername());
            return saved;
        });
    }

    private RegisteredUser registerAndVerify(String prefix, String role) {
        String username = unique(prefix);
        String email = username + "@example.test";
        RegistrationResponse challenge = register(email, username, "V32-safe-test-password", role).getBody();
        assertThat(challenge).isNotNull();
        AuthResponse session = verify(challenge.challengeId(), extractCode(lastMail()).code());
        return new RegisteredUser(email, username, session.getUser().getId(), session.getToken());
    }

    private String recordAsset(String ownerId, String suffix) {
        String url = "https://res.cloudinary.com/local-test/image/upload/v1/" + suffix + "-" + UUID.randomUUID() + ".png";
        assetRegistry.recordUpload("client", ownerId,
                new CloudinaryService.UploadResult(url, "test/" + suffix + "-" + UUID.randomUUID(), "png"));
        return url;
    }

    private static PostDTO postWithImage(String url) {
        return PostDTO.builder().content("Prueba de titularidad").imageUrl(url).build();
    }

    private ResponseEntity<RegistrationResponse> register(String email, String username,
                                                           String password, String requestedRole) {
        return http.postForEntity("/api/v1/auth/register", Map.of(
                "email", email,
                "username", username,
                "password", password,
                "fullName", "Usuario de pruebas",
                "acceptedTerms","DEMO-2026-01", "role", requestedRole), RegistrationResponse.class);
    }

    private AuthResponse verify(String challengeId, String code) {
        ResponseEntity<AuthResponse> response = http.postForEntity("/api/v1/auth/email/verify", Map.of(
                "challengeId", challengeId,
                "code", code), AuthResponse.class);
        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(response.getBody()).isNotNull();
        assertThat(response.getBody().getTokenType()).isEqualTo("Bearer");
        assertThat(response.getBody().getExpiresInMs()).isPositive();
        return response.getBody();
    }

    private void assertSessionPersisted(AuthResponse response) {
        String tokenFingerprint = jdbc.queryForObject(
                "select session_token from sesiones_cliente where cliente_id = ?",
                String.class, response.getUser().getId());
        assertThat(tokenFingerprint).matches("v1:[0-9a-f]{64}");
        assertThat(response.getToken()).hasSizeGreaterThan(191);
    }

    private SimpleMailMessage lastMail() {
        ArgumentCaptor<SimpleMailMessage> captor = ArgumentCaptor.forClass(SimpleMailMessage.class);
        org.mockito.Mockito.verify(mailSender, org.mockito.Mockito.atLeastOnce()).send(captor.capture());
        List<SimpleMailMessage> messages = captor.getAllValues();
        return messages.get(messages.size() - 1);
    }

    private VerificationCode extractCode(SimpleMailMessage message) {
        String body = message.getText();
        Matcher code = Pattern.compile("es: ([0-9]{6})").matcher(body);
        assertThat(code.find()).as("six-digit OTP is included only in the mocked email").isTrue();
        assertThat(body).contains("Vence en 15 minutos", "Si no solicitaste esto").doesNotContain("desafío");
        // El identificador ya no viaja en el correo: se busca el reto cuyo código coincide.
        String challenge = jdbc.queryForList("select id,code from tokens_recuperacion where email=?", message.getTo()[0]).stream()
                .filter(row -> passwordEncoder.matches(code.group(1), row.get("code").toString()))
                .map(row -> row.get("id").toString()).findFirst().orElseThrow();
        return new VerificationCode(challenge, code.group(1));
    }

    private ResponseEntity<UserResponse> currentUser(String token) {
        return http.exchange("/api/v1/auth/me", HttpMethod.GET,
                new HttpEntity<>(headers(token)), UserResponse.class);
    }

    private static HttpHeaders headers(String token) {
        HttpHeaders headers = new HttpHeaders();
        if (token != null) headers.setBearerAuth(token);
        return headers;
    }

    private static String unique(String prefix) {
        return prefix + "_" + UUID.randomUUID().toString().replace("-", "");
    }

    private record VerificationCode(String challengeId, String code) {}
    private record RegisteredUser(String email, String username, String userId, String token) {}
}
