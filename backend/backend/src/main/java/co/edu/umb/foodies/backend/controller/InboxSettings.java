package co.edu.umb.foodies.backend.controller;

import co.edu.umb.foodies.backend.security.jwt.JwtUtil;
import co.edu.umb.foodies.backend.service.PushTokenCipher;
import jakarta.servlet.http.HttpServletRequest;
import java.security.GeneralSecurityException;
import java.util.*;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/v1/inbox")
public class InboxSettings {
    private final JdbcTemplate db;
    private final JwtUtil jwt;
    private final PushTokenCipher cipher;
    /** Push se activa al registrar el teléfono, salvo lo que la persona ya haya decidido. */
    private static final List<String> PUSH_DEFAULTS=List.of("like","comentario","seguidor","reserva","respuesta_resena","pqrs");
    public InboxSettings(JdbcTemplate db, JwtUtil jwt, PushTokenCipher cipher) {
        this.db=db;
        this.jwt=jwt;
        this.cipher=cipher;
    }

    private boolean staff(HttpServletRequest r) {
        return r.isUserInRole("MODERADOR") || r.isUserInRole("ADMIN_SISTEMA");
    }
    private String owner(HttpServletRequest r) {return staff(r) ? "empleado_id" : "cliente_id";}
    private List<String> types(HttpServletRequest r) {
        return staff(r) ? List.of("nuevo_reporte","nuevo_restaurante","escalamiento","nueva_pqrs","publicacion_revision")
            : List.of("like","comentario","seguidor","respuesta_resena","promocion","reserva","pqrs","equipo","moderacion");
    }
    private List<String> channels(HttpServletRequest r) {
        return staff(r) ? List.of("in_app","email") : List.of("in_app","email","push");
    }
    @GetMapping("/preferences")
    public Map<String,Object> preferences(HttpServletRequest r) {
        return Map.of("types",types(r),"channels",channels(r),"preferences",
            db.queryForList("SELECT canal AS channel,tipo AS type,habilitada AS enabled,UNIX_TIMESTAMP(silencio_hasta) AS mutedUntil FROM preferencias_aviso WHERE "+owner(r)+"=?",r.getUserPrincipal().getName()));
    }

    public record Setting(String type,String channel,Boolean enabled,Long mutedUntil) {}
    @PutMapping("/preferences")
    @Transactional
    public void save(HttpServletRequest r,@RequestBody Setting p) {
        if(p.type==null || p.channel==null || !types(r).contains(p.type) || !channels(r).contains(p.channel)
            || p.enabled==null || (p.mutedUntil!=null && (p.mutedUntil<0 || p.mutedUntil>2147483647L)))
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
        db.update("INSERT INTO preferencias_aviso(id,"+owner(r)+",canal,tipo,habilitada,silencio_hasta) VALUES(UUID(),?,?,?,?,FROM_UNIXTIME(?)) "+
            "ON DUPLICATE KEY UPDATE habilitada=?,silencio_hasta=FROM_UNIXTIME(?)",
            r.getUserPrincipal().getName(),p.channel,p.type,p.enabled,p.mutedUntil,p.enabled,p.mutedUntil);
    }

    public record Registration(String token) {
        @Override public String toString(){ return "Registration[redacted]"; }
    }
    @PutMapping("/devices/{installation}")
    @Transactional
    public void register(HttpServletRequest r,@PathVariable UUID installation,@RequestBody Registration device)
            throws GeneralSecurityException {
        if(!cipher.ready()) throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE);
        if(device.token==null || !device.token.matches("[A-Za-z0-9_:.~-]{32,4096}"))
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
        String user=r.getUserPrincipal().getName();
        String hash=jwt.sessionTokenKey(JwtUtil.bearerToken(r.getHeader("Authorization")));
        var sessions=db.queryForList("SELECT id FROM sesiones_cliente WHERE cliente_id=? AND session_token=? AND activa=1 AND expires_at>NOW() FOR UPDATE",String.class,user,hash);
        if(sessions.size()!=1) throw new ResponseStatusException(HttpStatus.UNAUTHORIZED);
        String id=installation.toString();
        var existing=db.queryForList("SELECT cliente_id FROM dispositivos_push WHERE instalacion=? FOR UPDATE",String.class,id);
        if(!existing.isEmpty() && !existing.get(0).equals(user))throw new ResponseStatusException(HttpStatus.CONFLICT);
        byte[] fingerprint=cipher.fingerprint(device.token);
        byte[] encrypted=cipher.encrypt(device.token,user,id);
        try {
            if(existing.isEmpty())
                db.update("INSERT INTO dispositivos_push(id,cliente_id,sesion_id,instalacion,plataforma,cifrado,version_clave,huella) VALUES(UUID(),?,?,?,'android',?,1,?)",user,sessions.get(0),id,encrypted,fingerprint);
            else {
                db.update("UPDATE entregas_aviso e JOIN dispositivos_push d ON d.id=e.dispositivo SET e.estado='cancelada' WHERE d.instalacion=? AND e.estado='pendiente' AND d.sesion_id<>?",id,sessions.get(0));
                db.update("UPDATE dispositivos_push SET sesion_id=?,cifrado=?,huella=?,version_clave=1,renovado=NOW(6),baja=NULL WHERE instalacion=? AND cliente_id=?",sessions.get(0),encrypted,fingerprint,id,user);
            }
        } catch(org.springframework.dao.DuplicateKeyException conflict) {
            throw new ResponseStatusException(HttpStatus.CONFLICT);
        }
        for(String type:PUSH_DEFAULTS)
            db.update("INSERT INTO preferencias_aviso(id,cliente_id,canal,tipo,habilitada) VALUES(UUID(),?,'push',?,1) ON DUPLICATE KEY UPDATE id=id",user,type);
    }
    @DeleteMapping("/devices/{installation}")
    @Transactional
    public void forget(HttpServletRequest r,@PathVariable UUID installation) {
        db.update("UPDATE dispositivos_push SET baja=NOW(6),cifrado=NULL,huella=NULL WHERE cliente_id=? AND instalacion=? AND baja IS NULL",r.getUserPrincipal().getName(),installation.toString());
    }
}
