package co.edu.umb.foodies.backend.controller;

import co.edu.umb.foodies.backend.service.BusinessAccess;
import co.edu.umb.foodies.backend.service.CloudinaryAssetRegistry;
import co.edu.umb.foodies.backend.service.ReportFiles;
import java.math.BigDecimal;
import java.security.Principal;
import java.util.*;
import java.time.*;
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
public class BusinessController {
    private final BusinessAccess access;
    private final co.edu.umb.foodies.backend.service.PromotionLifecycle offers;
    private final JdbcTemplate db;
    private final CloudinaryAssetRegistry assets;

    private void visible(String id) {
        if(db.queryForList("SELECT id FROM restaurantes WHERE id=? AND estado='activo' AND deactivated_at IS NULL", id).isEmpty())
            throw new ResponseStatusException(NOT_FOUND);
    }

    @PostMapping("/restaurants/{id}/visit")
    @ResponseStatus(NO_CONTENT)
    public void visit(@PathVariable String id) {
        visible(id);
        db.update("""
            INSERT INTO analiticas_restaurante (id,restaurante_id,fecha,visitas_perfil)
            VALUES(UUID(),?,?,1) ON DUPLICATE KEY UPDATE visitas_perfil=COALESCE(visitas_perfil,0)+1
            """,id,LocalDate.now(ReportFiles.ZONE));
    }

    /** Una apertura por cliente, plato y día de Bogotá. El propietario no cuenta. */
    @PostMapping("/restaurants/{id}/menu/{item}/view")
    @ResponseStatus(NO_CONTENT)
    public void interest(Principal user,@PathVariable String id,@PathVariable String item) {
        visible(id);
        var owners=db.queryForList("""
            SELECT r.owner_id FROM menu_restaurante m JOIN restaurantes r ON r.id=m.restaurante_id
            WHERE m.id=? AND r.id=? AND m.disponible=1
            """,String.class,item,id);
        if(owners.isEmpty())throw new ResponseStatusException(NOT_FOUND);
        if(owners.get(0).equals(user.getName()))return;
        db.update("""
            INSERT INTO intereses_plato(cliente_id,plato_id,dia,restaurante_id) VALUES(?,?,?,?)
            ON DUPLICATE KEY UPDATE restaurante_id=intereses_plato.restaurante_id
            """,user.getName(),item,LocalDate.now(ReportFiles.ZONE),id);
    }

    @GetMapping("/business/{id}/legal")
    public Map<String,Object> legal(Principal user,@PathVariable String id){
        access.require(id,user.getName());
        var rows=db.queryForList("SELECT razon_social businessName,nit taxId,documento_url documentUrl FROM documentos_local WHERE restaurante_id=?",id);
        return rows.isEmpty()?Map.of():rows.get(0);
    }

    public record Legal(String businessName,String taxId,String documentUrl){
        @Override public String toString(){return "Legal[redacted]";}
    }
    @PutMapping("/business/{id}/legal")
    public void legal(Principal user,@PathVariable String id,@RequestBody Legal body){
        access.require(id,user.getName());
        String name=Objects.toString(body.businessName(),"").trim();
        String nit=Objects.toString(body.taxId(),"").replaceAll("[.\\s]","");
        String url=body.documentUrl();
        if(name.isEmpty()||name.length()>150)throw new ResponseStatusException(BAD_REQUEST,"Escribe la razón social (máximo 150 caracteres).");
        if(!nit.matches("[0-9]{6,10}(-[0-9])?"))throw new ResponseStatusException(BAD_REQUEST,"Escribe un NIT válido, por ejemplo 900123456-7.");
        if(url==null||url.isBlank()||url.length()>500)throw new ResponseStatusException(BAD_REQUEST,"Adjunta la imagen del documento.");
        // Lo aprobado no se reemplaza después sin una nueva revisión.
        if(!db.queryForList("""
                SELECT r.id FROM restaurantes r JOIN documentos_local d ON d.restaurante_id=r.id
                WHERE r.id=? AND r.estado IN ('activo','suspendido')
                """,String.class,id).isEmpty())
            throw new ResponseStatusException(CONFLICT,"La documentación ya fue aprobada. Solicita el cambio por Soporte.");
        if(!assets.attachIfOwned("client",user.getName(),url,"restaurant",id))throw new ResponseStatusException(FORBIDDEN,"Imagen no disponible para esta cuenta.");
        db.update("""
            INSERT INTO documentos_local(restaurante_id,razon_social,nit,documento_url) VALUES(?,?,?,?)
            ON DUPLICATE KEY UPDATE razon_social=?,nit=?,documento_url=?
            """,id,name,nit,url,name,nit,url);
    }

    @GetMapping("/restaurants/{id}/details")
    public Map<String,Object> details(@PathVariable String id){
        visible(id);
        return info(id);
    }

    private Map<String,Object> info(String id){
        return Map.of("gallery",db.queryForList("SELECT id,url FROM imagenes_restaurante WHERE restaurante_id=? AND tipo='galeria' ORDER BY orden,created_at",id),
            "hours",db.queryForList("""
               SELECT CONCAT('Día ',dia_semana) dia,hora_apertura,hora_cierre,cerrado FROM horarios_restaurante WHERE restaurante_id=?
               UNION ALL SELECT CAST(fecha AS CHAR),hora_apertura,hora_cierre,cerrado FROM horarios_especiales
               WHERE restaurante_id=? AND fecha>=? ORDER BY dia
               """,id,id,LocalDate.now(ReportFiles.ZONE)),
            "replies",db.queryForList("SELECT publicacion_id,respuesta FROM respuestas_resena WHERE publicacion_id IN (SELECT p.id "+BusinessAccess.PUBLIC_REVIEWS+")",id));
    }

    @GetMapping("/business/{id}")
    public Map<String,Object> dashboard(Principal user,@PathVariable String id){
        access.require(id,user.getName());
        var data=new HashMap<>(info(id));
        data.put("reviews",db.queryForList("SELECT p.id,p.contenido,p.calificacion "+BusinessAccess.PUBLIC_REVIEWS+" ORDER BY p.created_at DESC",id));
        data.put("menu",db.queryForList("SELECT nombre,operacion,categoria,precio,disponible,fecha FROM historial_menu WHERE restaurante_id=? ORDER BY id DESC",id));
        data.put("calendar",db.queryForList("""
            SELECT fecha_reserva dia,hora_reserva hora,estado,COUNT(*) reservas,SUM(num_personas) personas
            FROM reservas WHERE restaurante_id=? AND estado IN ('pendiente','confirmada') GROUP BY fecha_reserva,hora_reserva,estado ORDER BY dia,hora
            """,id));
        data.put("offers",offers.list(id));
        data.put("replyHistory",db.queryForList("SELECT h.publicacion_id,h.respuesta,h.fecha FROM historial_respuesta h WHERE h.publicacion_id IN (SELECT p.id "+BusinessAccess.PUBLIC_REVIEWS+") ORDER BY h.id DESC LIMIT 100",id));
        return data;
    }

    public record Hours(Integer day,LocalDate date,LocalTime opens,LocalTime closes,boolean closed){}
    @PutMapping("/business/{id}/hours")
    public void hours(Principal user,@PathVariable String id,@RequestBody Hours h){
        access.require(id,user.getName());
        if((h.day()==null)==(h.date()==null) || h.day()!=null && (h.day()<0 || h.day()>6)
                || !h.closed() && (h.opens()==null || h.closes()==null || !h.opens().isBefore(h.closes())))
            throw new ResponseStatusException(BAD_REQUEST);
        var start=h.closed()?null:h.opens();
        var end=h.closed()?null:h.closes();
        String update=" ON DUPLICATE KEY UPDATE hora_apertura=?,hora_cierre=?,cerrado=?";
        if(h.date()==null) db.update("INSERT INTO horarios_restaurante(id,restaurante_id,dia_semana,hora_apertura,hora_cierre,cerrado) VALUES(UUID(),?,?,?,?,?)"+update,
                id,h.day(),start,end,h.closed(),start,end,h.closed());
        else db.update("INSERT INTO horarios_especiales(restaurante_id,fecha,hora_apertura,hora_cierre,cerrado) VALUES(?,?,?,?,?)"+update,
                id,h.date(),start,end,h.closed(),start,end,h.closed());
    }

    public record Offer(String title,String description,LocalDate start,LocalDate end,String kind,BigDecimal value,boolean event){}
    @PostMapping("/business/{id}/offers")
    @ResponseStatus(CREATED)
    public void offer(Principal user,@PathVariable String id,@RequestBody Offer o){
        access.require(id,user.getName());
        if(o.title()==null||o.title().isBlank()||o.title().length()>100||o.start()==null||o.end()==null||o.end().isBefore(o.start())
            ||o.kind()==null||!Set.of("porcentaje","fijo").contains(o.kind())||o.value()==null||o.value().signum()<0||
            !o.event()&&o.value().signum()==0||o.kind().equals("porcentaje")&&o.value().compareTo(BigDecimal.valueOf(100))>0||
            o.value().compareTo(BigDecimal.valueOf(100000000))>=0 || o.value().scale()>2)throw new ResponseStatusException(BAD_REQUEST);
        db.update("""
          INSERT INTO promociones_restaurante(id,restaurante_id,titulo,descripcion,tipo_descuento,valor_descuento,fecha_inicio,fecha_fin,activa,evento)
          VALUES(UUID(),?,?,?,?,?,?,?,1,?)
          """,id,o.title().trim(),o.description(),o.kind(),o.value(),o.start(),o.end(),o.event());
    }

    @DeleteMapping("/business/{id}/offers/{item}")
    public void retire(Principal user,@PathVariable String id,@PathVariable String item){
        access.require(id,user.getName());
        offers.deactivate(id,item);
    }

    @PutMapping("/business/{id}/offers/{item}/reactivate")
    public void reactivate(Principal user,@PathVariable String id,@PathVariable String item,@RequestParam String revision){
        access.require(id,user.getName());
        offers.reactivate(id,item,revision);
    }

    @DeleteMapping("/business/{id}/offers/{item}/archive")
    public void archive(Principal user,@PathVariable String id,@PathVariable String item,@RequestParam String revision){
        access.require(id,user.getName());
        offers.archive(id,item,revision);
    }

    @PutMapping("/business/{id}/reviews/{post}")
    public void reply(Principal user,@PathVariable String id,@PathVariable String post,@RequestBody Map<String,String> data){
        access.require(id,user.getName());
        var text=data.get("text");
        if(text==null || text.isBlank() || text.length()>500)throw new ResponseStatusException(BAD_REQUEST);
        var clients=db.queryForList("SELECT p.cliente_id "+BusinessAccess.PUBLIC_REVIEWS+" AND p.id=? FOR UPDATE",String.class,id,post);
        if(clients.isEmpty())throw new ResponseStatusException(NOT_FOUND);
        db.update("""
            INSERT INTO historial_respuesta(publicacion_id,autor_id,respuesta)
            SELECT publicacion_id,?,respuesta FROM respuestas_resena WHERE publicacion_id=?
            """,user.getName(),post);
        db.update("INSERT INTO respuestas_resena(publicacion_id,respuesta) VALUES(?,?) ON DUPLICATE KEY UPDATE respuesta=?",post,text,text);
        db.update("""
            INSERT INTO notificaciones_cliente(id,cliente_id,tipo,titulo,mensaje,canal,recurso,recurso_id)
            VALUES(UUID(),?,'respuesta_resena','Respuesta del restaurante','Tu reseña recibió una respuesta','in_app','review_reply',?)
            """,clients.get(0),post);
    }

    @PostMapping("/business/{id}/gallery")
    public void add(Principal user,@PathVariable String id,@RequestBody Map<String,String> data){
        access.require(id,user.getName());
        var url=data.get("url");
        if(url==null||url.length()>500||!assets.attachIfOwned("client",user.getName(),url,"restaurant",id))
            throw new ResponseStatusException(FORBIDDEN);
        db.update("""
          INSERT INTO imagenes_restaurante(id,restaurante_id,cliente_id,url,tipo)
          SELECT UUID(),?,?,?,'galeria' WHERE NOT EXISTS
          (SELECT 1 FROM imagenes_restaurante WHERE restaurante_id=? AND url=?)
          """,id,user.getName(),url,id,url);
    }

    @DeleteMapping("/business/{id}/gallery/{item}")
    public void remove(Principal user,@PathVariable String id,@PathVariable String item){
        access.require(id,user.getName());
        if(db.update("DELETE FROM imagenes_restaurante WHERE id=? AND restaurante_id=? AND tipo='galeria'",item,id)!=1)
            throw new ResponseStatusException(NOT_FOUND);
    }
}
