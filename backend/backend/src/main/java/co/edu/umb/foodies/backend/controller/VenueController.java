package co.edu.umb.foodies.backend.controller;

import co.edu.umb.foodies.backend.service.BusinessAccess;
import java.security.Principal;
import co.edu.umb.foodies.backend.service.BookingFailure;
import java.time.*;
import java.util.*;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import static org.springframework.http.HttpStatus.*;

@RestController
@RequiredArgsConstructor
@RequestMapping("/api/v1")
@Transactional
public class VenueController {
    private final JdbcTemplate db;
    private final BusinessAccess access;
    static final ZoneId BOGOTA=ZoneId.of("America/Bogota");
    public record Capacity(int seats){}
    public record Entry(String code){}
    public record Member(String username,String job,String permission){}
    public record Choice(boolean accept){}

    @PutMapping("/business/{id}/capacity")
    public void capacity(Principal user,@PathVariable String id,@RequestBody Capacity limit) {
        access.require(id,user.getName());
        if(limit.seats()<1||limit.seats()>9999)throw new ResponseStatusException(BAD_REQUEST);
        if(!db.queryForList("""
            SELECT 1 FROM reservas WHERE restaurante_id=? AND estado IN ('pendiente','confirmada')
              AND fecha_reserva>=? GROUP BY fecha_reserva,HOUR(hora_reserva)
              HAVING SUM(num_personas)>? LIMIT 1
            """,id,LocalDate.now(BOGOTA),limit.seats()).isEmpty())throw new ResponseStatusException(CONFLICT);
        db.update("UPDATE restaurantes SET aforo=? WHERE id=?",limit.seats(),id);
    }

    @GetMapping("/business/{id}/capacity")
    public Map<String,Object> slots(Principal user,@PathVariable String id,@RequestParam LocalDate day){
        access.require(id,user.getName());
        return occupancy(id,day);
    }

    private Map<String,Object> occupancy(String id,LocalDate day){
        var result=new HashMap<String,Object>();
        result.put("capacity",db.queryForObject("SELECT aforo FROM restaurantes WHERE id=?",Integer.class,id));
        result.put("slots",db.queryForList("""
            SELECT h.hour,h.reserved,h.admitted,
              r.aforo-h.reserved available,ROUND(100*h.reserved/r.aforo,1) projected,
              ROUND(100*h.admitted/r.aforo,1) actual
            FROM (
              SELECT restaurante_id,HOUR(hora_reserva) AS `hour`,
               SUM(IF(estado IN ('pendiente','confirmada'),num_personas,0)) `reserved`,
               SUM(IF(ingreso_at IS NOT NULL,num_personas,0)) admitted
              FROM reservas WHERE restaurante_id=? AND fecha_reserva=?
              GROUP BY restaurante_id,HOUR(hora_reserva)
            ) h JOIN restaurantes r ON r.id=h.restaurante_id ORDER BY h.hour
            """,id,day));
        return result;
    }

    @PostMapping("/business/{id}/admission")
    public Map<String,Object> admit(Principal user,@PathVariable String id,@RequestBody Entry entry) {
        access.require(id,user.getName());
        return check(id,user.getName(),entry);
    }

    public static boolean inWindow(LocalDateTime appointment,LocalDateTime now){
        return !now.isBefore(appointment.minusMinutes(30)) && now.isBefore(appointment.plusMinutes(30));
    }

    public static void validateEntry(String state,boolean entered,LocalDateTime time,LocalDateTime now){
        if("cancelada".equals(state))throw new BookingFailure(CONFLICT,"CANCELLED","La reserva fue cancelada.");
        if(entered)throw new BookingFailure(CONFLICT,"ALREADY_USED","El ingreso ya está registrado.");
        if("completada".equals(state))throw new BookingFailure(CONFLICT,"COMPLETED","La reserva ya terminó.");
        if(!"confirmada".equals(state))throw new BookingFailure(CONFLICT,"NOT_CONFIRMED","La reserva no está confirmada.");
        if(!inWindow(time,now)){
            if(now.isBefore(time))throw new BookingFailure(CONFLICT,"TOO_EARLY","El ingreso abre 30 minutos antes de la cita.");
            throw new BookingFailure(CONFLICT,"EXPIRED","El plazo de ingreso ya venció.");
        }
    }

    private Map<String,Object> check(String id,String actor,Entry entry){
        String code=Objects.toString(entry.code(),"").replace(" ","").replace("-","").toUpperCase(Locale.ROOT);
        if(!code.matches("[0-9A-F]{20}"))throw new BookingFailure(BAD_REQUEST,"INVALID_CODE","Código no válido para este local.");
        var list=db.queryForList("""
            SELECT v.id,TIMESTAMP(v.fecha_reserva,v.hora_reserva) appointment,v.num_personas,v.estado,v.ingreso_at
            FROM reservas v JOIN restaurantes r ON r.id=v.restaurante_id
            WHERE v.restaurante_id=? AND v.codigo_ingreso=? AND r.estado='activo' AND r.deactivated_at IS NULL FOR UPDATE
            """,id,code);
        if(list.isEmpty()) throw new BookingFailure(CONFLICT,"INVALID_CODE","Código no válido para este local.");
        var row=list.get(0);
        var raw=row.get("appointment");
        var date=raw instanceof java.sql.Timestamp timestamp?timestamp.toLocalDateTime():(LocalDateTime)raw;
        validateEntry(""+row.get("estado"),row.get("ingreso_at")!=null,date,LocalDateTime.now(BOGOTA));
        if(db.update("UPDATE reservas SET ingreso_at=UTC_TIMESTAMP(6),ingreso_por=? WHERE id=? AND ingreso_at IS NULL AND estado='confirmada'",
              actor,row.get("id"))!=1)throw new ResponseStatusException(CONFLICT);
        return Map.of("admitted",true,"people",row.get("num_personas"));
    }

    @GetMapping("/business/{id}/team")
    public Map<String,Object> team(Principal user,@PathVariable String id){
        access.require(id,user.getName());
        return Map.of("members",db.queryForList("""
             SELECT e.cliente_id,c.username,c.full_name,e.cargo,e.permiso,e.estado
             FROM equipo_restaurante e JOIN clientes c ON c.id=e.cliente_id WHERE restaurante_id=? ORDER BY c.username
             """,id),"history",db.queryForList("""
             SELECT c.username,b.accion,b.fecha,UNIX_TIMESTAMP(b.fecha) epoch,b.cargo,b.permiso,a.username actor FROM bitacora_equipo b
             JOIN clientes c ON c.id=b.cliente_id JOIN clientes a ON a.id=b.actor_id
             WHERE b.restaurante_id=? ORDER BY b.id DESC LIMIT 50
             """,id));
    }

    private void audit(String id,String client,String actor,String action){
        db.update("""
            INSERT INTO bitacora_equipo(restaurante_id,cliente_id,actor_id,accion,cargo,permiso)
            SELECT restaurante_id,cliente_id,?,?,cargo,permiso FROM equipo_restaurante WHERE restaurante_id=? AND cliente_id=?
            """,actor,action,id,client);
        if(!"Ingreso".equals(action)){
            db.update("""
                INSERT INTO notificaciones_cliente(id,cliente_id,tipo,titulo,mensaje,canal,recurso,recurso_id)
                SELECT UUID(),IF(owner_id=?, ?,owner_id),'equipo',?,CONCAT(nombre,' · Consulta Equipo e invitaciones.'),'in_app','team',id
                FROM restaurantes WHERE id=?
                """,actor,client,action,id);
        }
    }

    @PostMapping("/business/{id}/team")
    public void invite(Principal user,@PathVariable String id,@RequestBody Member member){
        access.require(id,user.getName());
        validate(member);
        var ids=db.queryForList("SELECT id FROM clientes WHERE username=? AND rol='foodie' AND is_active=1 AND email_verified=1",
                String.class,Objects.toString(member.username(),"").trim());
        if(ids.size()!=1)throw new ResponseStatusException(NOT_FOUND);
        String client=ids.get(0);
        var states=db.queryForList("SELECT estado FROM equipo_restaurante WHERE restaurante_id=? AND cliente_id=? FOR UPDATE",String.class,id,client);
        if(!states.isEmpty() && !"inactivo".equals(states.get(0)))throw new ResponseStatusException(CONFLICT);
        db.update("""
            INSERT INTO equipo_restaurante(restaurante_id,cliente_id,cargo,permiso,estado)
            VALUES(?,?,?,?,'invitado') ON DUPLICATE KEY UPDATE cargo=?,permiso=?,estado='invitado'
            """,id,client,member.job().trim(),member.permission(),member.job().trim(),member.permission());
        audit(id,client,user.getName(),states.isEmpty()?"Invitación al equipo":"Nueva invitación al equipo");
    }

    private void validate(Member m){
        if(m.job()==null||m.job().isBlank()||m.job().length()>60||
           !List.of("agenda","recepcion").contains(Objects.toString(m.permission(),"")))throw new ResponseStatusException(BAD_REQUEST);
    }

    @PutMapping("/business/{id}/team/{client}")
    public void edit(Principal user,@PathVariable String id,@PathVariable String client,@RequestBody Member m){
        access.require(id,user.getName());
        validate(m);
        var before=db.queryForList("SELECT cargo,permiso FROM equipo_restaurante WHERE restaurante_id=? AND cliente_id=? AND estado<>'inactivo' FOR UPDATE",id,client);
        if(before.isEmpty())throw new ResponseStatusException(CONFLICT);
        if(m.job().trim().equals(before.get(0).get("cargo"))&&m.permission().equals(before.get(0).get("permiso")))return;
        if(db.update("UPDATE equipo_restaurante SET cargo=?,permiso=? WHERE restaurante_id=? AND cliente_id=? AND estado<>'inactivo'",
                m.job().trim(),m.permission(),id,client)!=1)throw new ResponseStatusException(CONFLICT);
        audit(id,client,user.getName(),"Actualización de cargo o permisos");
    }

    @DeleteMapping("/business/{id}/team/{client}")
    public void remove(Principal user,@PathVariable String id,@PathVariable String client){
        access.require(id,user.getName());
        deactivate(id,client,user.getName());
    }
    private void deactivate(String id,String client,String actor){
        if(db.update("UPDATE equipo_restaurante SET estado='inactivo' WHERE restaurante_id=? AND cliente_id=? AND estado<>'inactivo'",
                id,client)!=1)throw new ResponseStatusException(CONFLICT);
        audit(id,client,actor,actor.equals(client)?"Invitación rechazada o vínculo retirado":"Acceso al equipo desactivado");
    }

    @GetMapping("/team")
    public List<Map<String,Object>> mine(Principal user){
        return db.queryForList("""
             SELECT r.id,r.nombre,e.cargo,e.permiso,e.estado FROM equipo_restaurante e
             JOIN restaurantes r ON r.id=e.restaurante_id WHERE cliente_id=? AND e.estado<>'inactivo'
               AND r.estado='activo' AND r.deactivated_at IS NULL
             """,user.getName());
    }

    @PutMapping("/team/{id}")
    public void accept(Principal user,@PathVariable String id,@RequestBody Choice choice){
        String actor=user.getName();
        if(!choice.accept()){deactivate(id,actor,actor);return;}
        if(db.update("UPDATE equipo_restaurante SET estado='activo' WHERE restaurante_id=? AND cliente_id=? AND estado='invitado'",
              id,actor)!=1)throw new ResponseStatusException(CONFLICT);
        audit(id,actor,actor,"Invitación aceptada");
    }

    private String permission(String id,String actor){
        if(db.queryForList("SELECT id FROM restaurantes WHERE id=? AND estado='activo' AND deactivated_at IS NULL FOR UPDATE",id).isEmpty())
            throw new ResponseStatusException(FORBIDDEN);
        var permissions=db.queryForList("SELECT permiso FROM equipo_restaurante WHERE restaurante_id=? AND cliente_id=? AND estado='activo' FOR UPDATE",String.class,id,actor);
        if(permissions.isEmpty())throw new ResponseStatusException(FORBIDDEN);
        return permissions.get(0);
    }

    @GetMapping("/team/{id}/capacity")
    public Map<String,Object> agenda(Principal user,@PathVariable String id,@RequestParam LocalDate day){
        permission(id,user.getName());
        return occupancy(id,day);
    }

    @PostMapping("/team/{id}/admission")
    public Map<String,Object> receive(Principal user,@PathVariable String id,@RequestBody Entry entry){
        String actor=user.getName();
        if(!"recepcion".equals(permission(id,actor)))throw new ResponseStatusException(FORBIDDEN);
        var result=check(id,actor,entry);
        audit(id,actor,actor,"Ingreso");
        return result;
    }
}
