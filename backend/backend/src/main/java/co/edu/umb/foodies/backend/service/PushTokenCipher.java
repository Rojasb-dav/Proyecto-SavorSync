package co.edu.umb.foodies.backend.service;

import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.SecureRandom;
import java.util.Base64;
import javax.crypto.Cipher;
import javax.crypto.Mac;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.SecretKeySpec;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

/** AES/GCM con nonce de 12 bytes al inicio y contexto "usuario:instalacion". Sin clave de 32 bytes, push queda apagado. */
@Component
public class PushTokenCipher {
    private final byte[] key;
    private final SecureRandom random = new SecureRandom();

    public PushTokenCipher(@Value("${app.push.key:}") String encoded) {
        byte[] decoded;
        try {
            decoded = Base64.getDecoder().decode(encoded.trim());
        } catch (IllegalArgumentException invalid) {
            decoded = new byte[0];
        }
        key = decoded;
    }

    public boolean ready() {
        return key.length == 32;
    }

    public byte[] fingerprint(String token) throws GeneralSecurityException {
        return mac().doFinal(token.getBytes(StandardCharsets.UTF_8));
    }

    public byte[] encrypt(String token, String user, String installation) throws GeneralSecurityException {
        byte[] nonce = new byte[12];
        random.nextBytes(nonce);
        byte[] payload = cipher(Cipher.ENCRYPT_MODE, nonce, user, installation)
                .doFinal(token.getBytes(StandardCharsets.UTF_8));
        return ByteBuffer.allocate(12 + payload.length).put(nonce).put(payload).array();
    }

    public String decrypt(byte[] stored, String user, String installation) throws GeneralSecurityException {
        if (stored == null || stored.length <= 28) throw new GeneralSecurityException("Registro de equipo inválido");
        byte[] nonce = java.util.Arrays.copyOf(stored, 12);
        return new String(cipher(Cipher.DECRYPT_MODE, nonce, user, installation)
                .doFinal(stored, 12, stored.length - 12), StandardCharsets.UTF_8);
    }

    private Mac mac() throws GeneralSecurityException {
        if (!ready()) throw new GeneralSecurityException("Push sin clave configurada");
        Mac mac = Mac.getInstance("HmacSHA256");
        mac.init(new SecretKeySpec(key, "HmacSHA256"));
        return mac;
    }

    private Cipher cipher(int mode, byte[] nonce, String user, String installation) throws GeneralSecurityException {
        byte[] derived = mac().doFinal("push-key-v1".getBytes(StandardCharsets.US_ASCII));
        Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
        cipher.init(mode, new SecretKeySpec(derived, "AES"), new GCMParameterSpec(128, nonce));
        cipher.updateAAD((user + ":" + installation).getBytes(StandardCharsets.UTF_8));
        return cipher;
    }
}
