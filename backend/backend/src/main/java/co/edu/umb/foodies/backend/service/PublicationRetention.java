package co.edu.umb.foodies.backend.service;

import java.time.LocalDateTime;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.scheduling.annotation.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@EnableScheduling
@RequiredArgsConstructor
public class PublicationRetention {
    private final JdbcTemplate db;

    @Scheduled(fixedDelay=3600000,initialDelay=60000)
    @Transactional
    public void sweep() { purge(LocalDateTime.now()); }

    @Transactional
    public int purge(LocalDateTime now) {
        var ids=db.queryForList("""
            SELECT id FROM publicaciones WHERE deleted_at<=? AND purged_at IS NULL
            ORDER BY id FOR UPDATE
            """,String.class,now.minusDays(7));
        for(String id:ids) {
            db.update("DELETE FROM revisiones_publicacion WHERE publicacion_id=?",id);
            db.update("DELETE FROM imagenes_publicacion WHERE publicacion_id=?",id);
            db.update("DELETE FROM historial_respuesta WHERE publicacion_id=?",id);
            db.update("DELETE FROM respuestas_resena WHERE publicacion_id=?",id);
            db.update("DELETE FROM likes WHERE publicacion_id=?",id);
            db.update("UPDATE comentarios SET estado='eliminado', contenido='' WHERE publicacion_id=?",id);
            // Retain only identity links needed by report FKs. Never delete an external asset here.
            db.update("""
                UPDATE publicaciones SET contenido='',calificacion=NULL,conteo_likes=0,
                   conteo_comentarios=0,restaurante_id=NULL,purged_at=? WHERE id=?
                """,now,id);
        }
        return ids.size();
    }
}
