package co.edu.umb.foodies.backend.controller;

import co.edu.umb.foodies.backend.service.AuthService;
import co.edu.umb.foodies.backend.model.PasswordResetToken;
import co.edu.umb.foodies.backend.repository.PasswordResetTokenRepository;
import co.edu.umb.foodies.backend.security.jwt.JwtUtil;
import jakarta.servlet.http.HttpServletRequest;
import java.security.Principal;
import java.util.*;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import static org.springframework.http.HttpStatus.*;

@RestController
@RequestMapping("/api/v1/staff")
@RequiredArgsConstructor
@Transactional
public class InstitutionController {
    private final JdbcTemplate db;
    private final PasswordEncoder encoder;
    private final PasswordResetTokenRepository tokens;
    private final JwtUtil jwt;

    @GetMapping("/venues")
    public Map<String,Object> venues(){
        return Map.of("venues",db.queryForList("""
            SELECT r.id,r.nombre,r.direccion,r.categoria,r.estado,r.image_url,c.username,c.full_name,
              r.telefono,r.ciudad,r.sitio_web,r.descripcion,UNIX_TIMESTAMP(r.fecha_aprobacion) aprobacion,
              d.razon_social,d.nit,d.documento_url
            FROM restaurantes r JOIN clientes c ON c.id=r.owner_id
              LEFT JOIN documentos_local d ON d.restaurante_id=r.id WHERE r.deactivated_at IS NULL
            ORDER BY r.estado='pendiente' DESC,r.nombre
            """),"history",db.queryForList("""
            SELECT d.restaurante_id,d.decision,d.motivo,e.username,UNIX_TIMESTAMP(d.fecha) epoch
            FROM decisiones_local d JOIN empleados e ON e.id=d.empleado_id ORDER BY d.id DESC
            """));
    }

    @GetMapping("/me")
    public Map<String,Object> profile(Principal actor,HttpServletRequest request){
        String id=actor.getName();
        String key=jwt.sessionTokenKey(JwtUtil.bearerToken(request.getHeader("Authorization")));
        return Map.of("account",db.queryForMap("""
            SELECT full_name,username,cargo,
              (SELECT COUNT(*) FROM acciones_moderacion WHERE empleado_id=?) actuaciones,
              (SELECT COUNT(DISTINCT reporte_id) FROM acciones_moderacion WHERE empleado_id=?) reportes,
              (SELECT COUNT(*) FROM pqrs WHERE empleado_id=?) casos
            FROM empleados WHERE id=?
            """,id,id,id,id),
            "sessions",db.queryForList("""
               SELECT id,plataforma,UNIX_TIMESTAMP(created_at) epoch,IF(session_token=?,1,0) actual
               FROM sesiones_empleado WHERE empleado_id=? AND activa=1 AND expires_at>NOW() ORDER BY created_at DESC
               """,key,id));
    }

    public record Name(String name){}
    @PutMapping("/me")
    public void rename(Principal actor,@RequestBody Name input){
        if(input.name()==null||input.name().isBlank()||input.name().length()>100)throw new ResponseStatusException(BAD_REQUEST);
        db.update("UPDATE empleados SET full_name=? WHERE id=? AND is_active=1",input.name().trim(),actor.getName());
    }
    public record Change(String current,String replacement){
        @Override public String toString(){return "Change[redacted]";}
    }
    @PutMapping("/me/password")
    public void change(Principal actor,@RequestBody Change input){
        String id=actor.getName();
        AuthService.validatePassword(input.replacement());
        if(input.current()==null || input.current().getBytes(java.nio.charset.StandardCharsets.UTF_8).length>72 ||
           input.current().equals(input.replacement()))throw new ResponseStatusException(BAD_REQUEST);
        var hashes=db.queryForList("SELECT password FROM empleados WHERE id=? AND is_active=1 AND email_verified=1 FOR UPDATE",String.class,id);
        if(hashes.size()!=1||!encoder.matches(input.current(),hashes.get(0)))throw new ResponseStatusException(FORBIDDEN);
        db.update("UPDATE empleados SET password=? WHERE id=?",encoder.encode(input.replacement()),id);
        tokens.consumeActiveForIdentity(id,PasswordResetToken.IdentityType.employee,PasswordResetToken.Purpose.PASSWORD_RESET);
        db.update("UPDATE sesiones_empleado SET activa=0 WHERE empleado_id=? AND activa=1",id);
    }
    @DeleteMapping("/me/sessions/{id}")
    public void revoke(Principal actor,@PathVariable String id){
        if(db.update("UPDATE sesiones_empleado SET activa=0 WHERE empleado_id=? AND id=? AND activa=1",actor.getName(),id)!=1)
            throw new ResponseStatusException(NOT_FOUND);
    }
}
