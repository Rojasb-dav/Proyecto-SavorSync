package co.edu.umb.foodies.backend;

import co.edu.umb.foodies.backend.dto.response.AuthResponse;
import co.edu.umb.foodies.backend.model.Employee;
import co.edu.umb.foodies.backend.model.User;
import co.edu.umb.foodies.backend.repository.EmployeeRepository;
import co.edu.umb.foodies.backend.repository.UserRepository;
import co.edu.umb.foodies.backend.service.AccountIdentityRegistry;
import co.edu.umb.foodies.backend.service.CloudinaryService;
import co.edu.umb.foodies.backend.service.UserService;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.resttestclient.TestRestTemplate;
import org.springframework.boot.resttestclient.autoconfigure.AutoConfigureTestRestTemplate;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.transaction.support.TransactionTemplate;

import java.util.Map;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;

@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@AutoConfigureTestRestTemplate
@ActiveProfiles("test")
@EnabledIfEnvironmentVariable(named = "SAVORSYNC_V36D3A_REFERENCE", matches = "true")
@EnabledIfEnvironmentVariable(named = "SAVORSYNC_SESSION_MYSQL_URL",
        matches = "jdbc:mysql://127\\.0\\.0\\.1:3306/foodies_db\\?.*")
class SessionLifecycleReferenceTest {
    private static final String SIGNING_KEY = UUID.randomUUID() + ":" + UUID.randomUUID();

    @Autowired private TestRestTemplate http;
    @Autowired private TransactionTemplate transactions;
    @Autowired private UserRepository clients;
    @Autowired private EmployeeRepository employees;
    @Autowired private AccountIdentityRegistry identities;
    @Autowired private UserService userService;
    @Autowired private JdbcTemplate jdbc;
    @Autowired private PasswordEncoder encoder;
    @MockitoBean private JavaMailSender mail;
    @MockitoBean private CloudinaryService cloudinary;

    @DynamicPropertySource
    static void properties(DynamicPropertyRegistry properties) {
        properties.add("spring.datasource.url", () -> System.getenv("SAVORSYNC_SESSION_MYSQL_URL"));
        properties.add("spring.datasource.username", () -> System.getenv("SAVORSYNC_SESSION_MYSQL_USER"));
        properties.add("spring.datasource.password", () -> System.getenv("SAVORSYNC_SESSION_MYSQL_PASSWORD"));
        properties.add("app.jwt.secret", () -> SIGNING_KEY);
        properties.add("app.flyway.enabled", () -> "true");
        properties.add("cloudinary.cloud-name", () -> "local-test");
        properties.add("cloudinary.api-key", () -> "local-test");
        properties.add("cloudinary.api-secret", () -> "local-test");
    }

    @ParameterizedTest
    @ValueSource(strings = {"foodie", "moderador", "admin_sistema"})
    void revokedJwtStaysRevokedAcrossAccountRehabilitation(String role) {
        boolean client = role.equals("foodie");
        String id = UUID.randomUUID().toString();
        String username = "char" + id.substring(0, 8);
        String email = username + "@example.test";
        String password = UUID.randomUUID().toString();
        transactions.executeWithoutResult(ignored -> {
            String hash = encoder.encode(password);
            if (client) {
                clients.saveAndFlush(User.builder().id(id).username(username).email(email)
                        .password(hash).fullName("Local synthetic account").role(User.Role.foodie)
                        .isActive(true).emailVerified(true).build());
            } else {
                employees.saveAndFlush(Employee.builder().id(id).username(username).email(email)
                        .password(hash).fullName("Local synthetic account").role(Employee.Role.valueOf(role))
                        .isActive(true).emailVerified(true).build());
            }
            identities.register(client ? "client" : "employee", id, email, username);
        });

        String original = login(email, password, role);
        assertThat(protectedStatus(original)).isEqualTo(HttpStatus.OK);
        assertThat(http.exchange("/api/v1/auth/logout", HttpMethod.POST, bearer(original), Void.class)
                .getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(protectedStatus(original)).isEqualTo(HttpStatus.UNAUTHORIZED);

        if (client) {
            userService.toggleUserStatus(id);
            userService.toggleUserStatus(id);
        } else {
            assertThat(jdbc.update("UPDATE empleados SET is_active = FALSE WHERE id = ?", id)).isEqualTo(1);
            assertThat(jdbc.update("UPDATE empleados SET is_active = TRUE WHERE id = ?", id)).isEqualTo(1);
        }
        assertThat(protectedStatus(original)).isEqualTo(HttpStatus.UNAUTHORIZED);
        String fresh = login(email, password, role);
        assertThat(fresh.equals(original)).isFalse();
        assertThat(protectedStatus(fresh)).isEqualTo(HttpStatus.OK);
        assertThat(http.exchange("/api/v1/auth/logout", HttpMethod.POST, bearer(fresh), Void.class)
                .getStatusCode()).isEqualTo(HttpStatus.OK);
    }

    private String login(String email, String password, String role) {
        var response = http.postForEntity("/api/v1/auth/login",
                Map.of("email", email, "password", password), AuthResponse.class);
        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);
        var body = response.getBody();
        assertThat(body != null && body.getToken() != null && !body.getToken().isBlank()).isTrue();
        assertThat(body.getUser().getRole()).isEqualTo(role);
        return body.getToken();
    }

    private HttpStatus protectedStatus(String token) {
        return HttpStatus.valueOf(http.exchange("/api/v1/auth/me", HttpMethod.GET, bearer(token), Void.class)
                .getStatusCode().value());
    }

    private static HttpEntity<Void> bearer(String token) {
        var headers = new HttpHeaders();
        headers.setBearerAuth(token);
        return new HttpEntity<>(headers);
    }
}
