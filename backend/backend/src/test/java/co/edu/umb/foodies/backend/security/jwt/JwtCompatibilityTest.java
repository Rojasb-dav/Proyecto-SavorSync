package co.edu.umb.foodies.backend.security.jwt;

import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import org.junit.jupiter.api.Test;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.Instant;
import java.util.Base64;
import java.util.HexFormat;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class JwtCompatibilityTest {

    private static final String KEY = "synthetic-fixture-with-utf8-ñ-" + "x".repeat(45);
    private final JwtUtil tokens = new JwtUtil(KEY, 60_000);

    @Test
    void readsReferenceCompactHs256ClaimsAndPreservesSessionFingerprint() throws Exception {
        String signed = signFixture();
        var claims = tokens.parse(signed);
        assertThat(claims.getSubject()).isEqualTo("fixture-user");
        assertThat(claims).containsEntry("role", "foodie").containsEntry("accountType", "client");
        assertThat(tokens.sessionTokenKey(signed)).isEqualTo("v1:" + HexFormat.of().formatHex(
                MessageDigest.getInstance("SHA-256").digest(signed.getBytes(StandardCharsets.UTF_8))));
    }

    @Test
    void issuesHs256UsingTheOriginalUtf8BytesEvenWithALongKey() throws Exception {
        var issued = tokens.issueToken("fixture-user", "fixture@example.test", "foodie", "client");
        String[] parts = issued.token().split("\\.");
        assertThat(parts).hasSize(3);
        var header = new String(Base64.getUrlDecoder().decode(parts[0]), StandardCharsets.UTF_8);
        assertThat(header).contains("\"alg\":\"HS256\"");
        assertThat(parts[2]).isEqualTo(referenceSignature(parts[0] + "." + parts[1]));
        assertThat(tokens.parse(issued.token()).getExpiration().toInstant()).isEqualTo(issued.expiresAt());
    }

    @Test
    void rejectsInvalidSignatureAndAnUnapprovedHmacAlgorithm() throws Exception {
        String valid = signFixture();
        String signature = valid.substring(valid.lastIndexOf('.') + 1);
        String altered = valid.substring(0, valid.lastIndexOf('.') + 1)
                + (signature.startsWith("A") ? "B" : "A") + signature.substring(1);
        assertThatThrownBy(() -> tokens.parse(altered)).isInstanceOf(JwtException.class);

        String alternateAlgorithm = Jwts.builder().subject("fixture-user")
                .signWith(new SecretKeySpec(KEY.getBytes(StandardCharsets.UTF_8), "HmacSHA384"), Jwts.SIG.HS384)
                .compact();
        assertThatThrownBy(() -> tokens.parse(alternateAlgorithm)).isInstanceOf(JwtException.class);
    }

    private static String signFixture() throws Exception {
        var encoder = Base64.getUrlEncoder().withoutPadding();
        String payload = "{\"sub\":\"fixture-user\",\"role\":\"foodie\",\"accountType\":\"client\",\"exp\":"
                + Instant.now().plusSeconds(60).getEpochSecond() + "}";
        String signed = encoder.encodeToString("{\"alg\":\"HS256\"}".getBytes(StandardCharsets.UTF_8))
                + "." + encoder.encodeToString(payload.getBytes(StandardCharsets.UTF_8));
        return signed + "." + referenceSignature(signed);
    }

    private static String referenceSignature(String signedPart) throws Exception {
        var mac = Mac.getInstance("HmacSHA256");
        mac.init(new SecretKeySpec(KEY.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
        return Base64.getUrlEncoder().withoutPadding().encodeToString(
                mac.doFinal(signedPart.getBytes(StandardCharsets.US_ASCII)));
    }
}
