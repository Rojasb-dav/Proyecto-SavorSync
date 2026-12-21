package co.edu.umb.foodies.backend.service;

import java.time.*;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import static org.springframework.http.HttpStatus.*;

@Service
public class PromotionLifecycle {
    private final JdbcTemplate db;
    private final Clock clock;

    @Autowired
    public PromotionLifecycle(JdbcTemplate db) { this(db, Clock.systemUTC()); }

    public PromotionLifecycle(JdbcTemplate db, Clock clock) {
        this.db=db;
        this.clock=clock;
    }

    private LocalDateTime now(){
        return LocalDateTime.ofInstant(clock.instant(),ZoneOffset.UTC).truncatedTo(ChronoUnit.MICROS);
    }

    // BusinessAccess locks the owning restaurant for all interactive writes.
    public List<Map<String,Object>> list(String restaurant){
        var time=now();
        return db.queryForList("""
            SELECT id,titulo,descripcion,evento,fecha_inicio,fecha_fin,activa,
                   DATE_FORMAT(desactivada_at,'%Y-%m-%dT%H:%i:%s.%fZ') AS revision,
                   TIMESTAMPDIFF(MICROSECOND,?,desactivada_at + INTERVAL 24 HOUR) DIV 1000 AS remainingMs,
                   (desactivada_at IS NOT NULL AND DATE(?) BETWEEN fecha_inicio AND fecha_fin) AS eligible
            FROM promociones_restaurante WHERE restaurante_id=? AND retirada_at IS NULL
              AND (desactivada_at IS NULL OR desactivada_at>?) ORDER BY fecha_inicio DESC,id
            """,time,time.minusHours(5),restaurant,time.minusHours(24));
    }

    public void deactivate(String restaurant,String item){
        // Repetir la baja no desplaza el vencimiento. Los eventos conservan su ciclo anterior.
        int changed=db.update("""
            UPDATE promociones_restaurante SET activa=0,desactivada_at=IF(evento,NULL,?)
            WHERE id=? AND restaurante_id=? AND activa=1 AND retirada_at IS NULL
            """,now(),item,restaurant);
        if(changed==0) requireItem(restaurant,item);
    }

    private void requireItem(String restaurant,String item){
        if(db.queryForList("SELECT id FROM promociones_restaurante WHERE id=? AND restaurante_id=? FOR UPDATE",
                item,restaurant).isEmpty()) throw new ResponseStatusException(NOT_FOUND);
    }

    public void reactivate(String restaurant,String item,String revision){
        requireItem(restaurant,item);
        var time=now();
        if(db.update("""
            UPDATE promociones_restaurante SET activa=1,desactivada_at=NULL
            WHERE id=? AND restaurante_id=? AND evento=0 AND activa=0 AND retirada_at IS NULL
              AND desactivada_at>? AND desactivada_at<=?
              AND DATE_FORMAT(desactivada_at,'%Y-%m-%dT%H:%i:%s.%fZ')=?
              AND DATE(?) BETWEEN fecha_inicio AND fecha_fin
            """,item,restaurant,time.minusHours(24),time,revision,time.minusHours(5))!=1)
            throw new ResponseStatusException(CONFLICT);
    }

    public void archive(String restaurant,String item,String revision){
        requireItem(restaurant,item);
        if(db.update("""
            UPDATE promociones_restaurante SET retirada_at=?
            WHERE id=? AND restaurante_id=? AND evento=0 AND activa=0 AND retirada_at IS NULL
              AND COALESCE(DATE_FORMAT(desactivada_at,'%Y-%m-%dT%H:%i:%s.%fZ'),'legacy')=?
            """,now(),item,restaurant,revision)==0 &&
            db.queryForList("SELECT id FROM promociones_restaurante WHERE id=? AND retirada_at IS NOT NULL",item).isEmpty())
            throw new ResponseStatusException(CONFLICT);
    }

    @Scheduled(fixedDelay=60000,initialDelay=10000)
    @Transactional
    public void expire(){
        var time=now();
        db.update("""
            UPDATE promociones_restaurante SET retirada_at=?
            WHERE activa=0 AND retirada_at IS NULL AND desactivada_at<=? AND evento=0
            """,time,time.minusHours(24));
    }
}
