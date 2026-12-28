package co.edu.umb.foodies.backend.controller;

import java.security.Principal;
import java.util.*;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import static org.springframework.http.HttpStatus.*;

@RestController
@RequiredArgsConstructor
@RequestMapping("/api/v1/social/analytics-consent")
@Transactional
public class ConsentController {
    private final JdbcTemplate db;
    public record OptIn(boolean consent,String age,String zone,String gender){}
    @GetMapping
    public Map<String,Object> get(Principal user){
        return db.queryForList("SELECT TRUE consent,edad age,zona zone,genero gender FROM consentimiento_analitica WHERE cliente_id=?",
                user.getName()).stream().findFirst().orElse(Map.of("consent",false));
    }
    @GetMapping("/terms")
    public Map<String,Object> terms(Principal actor){
        return db.queryForList("""
            SELECT terminos_version version, TIMESTAMPDIFF(SECOND,'1970-01-01',terminos_at) epoch
            FROM clientes WHERE id=?
            """,actor.getName()).stream().findFirst().orElseThrow(()->new ResponseStatusException(FORBIDDEN));
    }

    @PutMapping
    public void set(Principal user,@RequestBody OptIn v){
        if(!v.consent() || v.age()==null&&v.zone()==null&&v.gender()==null
            || v.age()!=null&&!Set.of("18-24","25-34","35-49","50+").contains(v.age())
            || v.zone()!=null&&!Set.of("Norte","Sur","Oriente","Occidente","Centro").contains(v.zone())
            || v.gender()!=null&&!Set.of("Mujer","Hombre","Otro").contains(v.gender()))
            throw new ResponseStatusException(BAD_REQUEST);
        db.update("""
          INSERT INTO consentimiento_analitica(cliente_id,edad,zona,genero,aceptado_at) VALUES(?,?,?,?,UTC_TIMESTAMP(6))
          ON DUPLICATE KEY UPDATE edad=?,zona=?,genero=?,aceptado_at=UTC_TIMESTAMP(6)
          """,user.getName(),v.age(),v.zone(),v.gender(),v.age(),v.zone(),v.gender());
    }
    @DeleteMapping
    public void revoke(Principal user){
        db.update("DELETE FROM consentimiento_analitica WHERE cliente_id=?",user.getName());
    }
}
