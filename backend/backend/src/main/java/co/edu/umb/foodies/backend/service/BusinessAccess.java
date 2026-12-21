package co.edu.umb.foodies.backend.service;

import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

@Service
@RequiredArgsConstructor
public class BusinessAccess {
    private final JdbcTemplate db;
    public void require(String id,String actor){
        if(db.queryForList("""
            SELECT id FROM restaurantes WHERE id=? AND owner_id=? AND deactivated_at IS NULL FOR UPDATE
            """,id,actor).isEmpty()) throw new ResponseStatusException(HttpStatus.FORBIDDEN);
    }

    public static final String PUBLIC_REVIEWS="""
        FROM publicaciones p JOIN clientes c ON c.id=p.cliente_id
        WHERE p.restaurante_id=? AND p.deleted_at IS NULL AND p.es_publica=1 AND p.estado='publicada'
        AND c.is_active=1 AND c.email_verified=1 AND c.private_account=0
        """;
}
