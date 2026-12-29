package co.edu.umb.foodies.backend.service;

import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.util.Base64;
import javax.crypto.Cipher;
import javax.crypto.Mac;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.SecretKeySpec;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

import static org.assertj.core.api.Assertions.*;

class PushTokenCipherTest {
    private static final byte[] KEY = "0123456789abcdef0123456789abcdef".getBytes(StandardCharsets.US_ASCII);
    private final PushTokenCipher cipher = new PushTokenCipher(Base64.getEncoder().encodeToString(KEY));

    @Test void recoversTheTokenOnlyForItsOwnAccountAndInstallation() throws Exception {
        byte[] stored = cipher.encrypt("token-sintetico", "u1", "i1");
        assertThat(cipher.decrypt(stored, "u1", "i1")).isEqualTo("token-sintetico");
        assertThat(cipher.encrypt("token-sintetico", "u1", "i1")).isNotEqualTo(stored);
        assertThat(cipher.fingerprint("token-sintetico")).hasSize(32).isEqualTo(cipher.fingerprint("token-sintetico"));
        assertThatThrownBy(() -> cipher.decrypt(stored, "u2", "i1")).isInstanceOf(GeneralSecurityException.class);
        assertThatThrownBy(() -> cipher.decrypt(stored, "u1", "i2")).isInstanceOf(GeneralSecurityException.class);
        assertThatThrownBy(() -> cipher.decrypt(new byte[12], "u1", "i1")).isInstanceOf(GeneralSecurityException.class);
        assertThatThrownBy(() -> cipher.decrypt(null, "u1", "i1")).isInstanceOf(GeneralSecurityException.class);
    }

    @Test void keepsTheStoredFormatOfVersionOne() throws Exception {
        byte[] stored = cipher.encrypt("token-sintetico", "u1", "i1");
        Mac mac = Mac.getInstance("HmacSHA256");
        mac.init(new SecretKeySpec(KEY, "HmacSHA256"));
        Cipher original = Cipher.getInstance("AES/GCM/NoPadding");
        original.init(Cipher.DECRYPT_MODE, new SecretKeySpec(mac.doFinal("push-key-v1".getBytes(StandardCharsets.US_ASCII)), "AES"),
                new GCMParameterSpec(128, stored, 0, 12));
        original.updateAAD("u1:i1".getBytes(StandardCharsets.UTF_8));
        assertThat(new String(original.doFinal(stored, 12, stored.length - 12), StandardCharsets.UTF_8)).isEqualTo("token-sintetico");
    }

    @ParameterizedTest
    @ValueSource(strings = {"", "no es base64", "Y29ydGE="})
    void withoutA32ByteKeyPushStaysOff(String key) {
        var off = new PushTokenCipher(key);
        assertThat(off.ready()).isFalse();
        assertThatThrownBy(() -> off.encrypt("t", "u", "i")).isInstanceOf(GeneralSecurityException.class);
    }
}
