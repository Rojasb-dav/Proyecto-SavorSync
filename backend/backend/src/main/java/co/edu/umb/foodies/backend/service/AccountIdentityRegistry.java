package co.edu.umb.foodies.backend.service;

import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;

import java.util.List;
import java.util.Locale;

@Service
public class AccountIdentityRegistry {

    private final JdbcTemplate jdbc;

    public AccountIdentityRegistry(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @Transactional(propagation = Propagation.MANDATORY)
    public void register(String identityType, String identityId, String email, String username) {
        register(identityType, identityId, email, username,
                "client".equals(identityType) ? "foodie" : "employee");
    }

    @Transactional(propagation = Propagation.MANDATORY)
    public void register(
            String identityType,
            String identityId,
            String email,
            String username,
            String requestedRole) {
        String table = switch (identityType) {
            case "client" -> "clientes";
            case "employee" -> "empleados";
            default -> throw new IllegalArgumentException("Tipo de identidad inválido");
        };
        if (jdbc.queryForList("SELECT id FROM " + table
                + " WHERE id = ? AND LOWER(TRIM(email)) = ? AND LOWER(TRIM(username)) = ?",
                String.class, identityId, normalize(email), normalize(username)).isEmpty()) {
            throw new IllegalStateException("La cuenta no corresponde a la identidad registrada.");
        }
        try {
            jdbc.update("""
                    INSERT INTO account_identity_registry
                      (identity_type, identity_id, email_normalized, username_normalized, requested_role)
                    VALUES (?, ?, ?, ?, ?)
                    """,
                    identityType,
                    identityId,
                    normalize(email),
                    normalize(username),
                    requestedRole);
        } catch (DataIntegrityViolationException duplicate) {
            throw new ResponseStatusException(HttpStatus.CONFLICT,
                    "El correo o nombre de usuario ya está registrado.");
        }
    }

    @Transactional
    public void updateUsername(String identityType, String identityId, String username) {
        try {
            int updated = jdbc.update("""
                    UPDATE account_identity_registry
                    SET username_normalized = ?
                    WHERE identity_type = ? AND identity_id = ?
                    """, normalize(username), identityType, identityId);
            if (updated != 1) {
                throw new IllegalStateException("No existe el registro de identidad asociado a la cuenta.");
            }
        } catch (DataIntegrityViolationException duplicate) {
            throw new ResponseStatusException(HttpStatus.CONFLICT,
                    "El nombre de usuario ya está registrado.");
        }
    }

    @Transactional(propagation = org.springframework.transaction.annotation.Propagation.MANDATORY)
    public void lockForChallenge(String identityType, String identityId) {
        jdbc.queryForObject("""
                SELECT identity_id FROM account_identity_registry
                WHERE identity_type = ? AND identity_id = ?
                FOR UPDATE
                """, String.class, identityType, identityId);
    }

    @Transactional(propagation = Propagation.MANDATORY)
    public boolean matchesForUpdate(String identityType, String identityId, String email, String username) {
        String expectedEmail = normalize(email);
        String expectedUsername = normalize(username);
        return !expectedEmail.isBlank() && !expectedUsername.isBlank() && jdbc.query("""
                SELECT email_normalized, username_normalized FROM account_identity_registry
                WHERE identity_type = ? AND identity_id = ?
                FOR UPDATE
                """, (result, rowNumber) -> expectedEmail.equals(result.getString(1))
                        && expectedUsername.equals(result.getString(2)), identityType, identityId)
                .stream().findFirst().orElse(false);
    }

    @Transactional
    public void requestRestaurantAdmin(String identityId) {
        lockForChallenge("client", identityId);
        jdbc.update("""
                UPDATE account_identity_registry SET requested_role = 'restaurant_admin'
                WHERE identity_type = 'client' AND identity_id = ?
                """, identityId);
    }

    @Transactional(readOnly = true)
    public String requestedRole(String identityType, String identityId) {
        List<String> roles = jdbc.query("""
                SELECT requested_role
                FROM account_identity_registry
                WHERE identity_type = ? AND identity_id = ?
                """,
                (result, rowNumber) -> result.getString(1),
                identityType,
                identityId);
        return roles.stream().findFirst().orElse(null);
    }

    private static String normalize(String value) {
        return value == null ? "" : value.trim().toLowerCase(Locale.ROOT);
    }
}