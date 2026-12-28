package co.edu.umb.foodies.backend.controller;

import co.edu.umb.foodies.backend.security.jwt.JwtUtil;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.websocket.*;
import jakarta.websocket.server.ServerContainer;
import jakarta.websocket.server.ServerEndpointConfig;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.*;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

import java.time.Instant;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;

/** One-use upgrade tickets. Only invalidations cross the socket, never application data. */
@RestController
@RequestMapping("/api/v1/sync")
public class LiveUpdates {
    private static final String ATTRIBUTE = LiveUpdates.class.getName();
    private record Access(Authentication auth, String fingerprint, Instant expiry, String role, boolean staff) {}
    private record Ticket(Access access, Instant until) {}
    private final Map<String,Ticket> pending = new ConcurrentHashMap<>();
    private final Map<Session,Access> connections = new ConcurrentHashMap<>();
    private final Map<Session,String> views = new ConcurrentHashMap<>();
    private final JwtUtil jwt;
    private final JdbcTemplate db;
    private final List<String> origins;

    public LiveUpdates(JwtUtil jwt, JdbcTemplate db,
          @Value("${app.cors.allowed-origins:http://localhost:8080,http://127.0.0.1:8080}") String origins) {
        this.jwt=jwt;
        this.db=db;
        this.origins=Arrays.stream(origins.split(",")).map(String::trim).filter(s->!s.isBlank()).toList();
    }

    @PostMapping("/ticket")
    public ResponseEntity<Map<String,String>> ticket(Authentication auth, HttpServletRequest request) {
        String token=JwtUtil.bearerToken(request.getHeader(HttpHeaders.AUTHORIZATION));
        if(token==null) throw new ResponseStatusException(HttpStatus.UNAUTHORIZED);
        var claims=jwt.parse(token);
        var access=new Access(auth,jwt.sessionTokenKey(token),claims.getExpiration().toInstant(),
                claims.get("role",String.class),"employee".equals(claims.get("accountType")));
        if(pending.size()>=256 || pending.values().stream().filter(t->t.access.fingerprint.equals(access.fingerprint)).count()>=6)
            throw new ResponseStatusException(HttpStatus.TOO_MANY_REQUESTS);
        String key="ss."+UUID.randomUUID();
        pending.put(key,new Ticket(access,Instant.now().plusSeconds(15)));
        return ResponseEntity.ok().cacheControl(CacheControl.noStore()).body(Map.of("ticket",key));
    }

    public boolean authenticateUpgrade(HttpServletRequest request) {
        String origin=request.getHeader("Origin");
        if(origin!=null && !origins.contains(origin)) return false;
        if(!"websocket".equalsIgnoreCase(request.getHeader("Upgrade"))) return false;
        String header=request.getHeader("Sec-WebSocket-Protocol");
        if(header==null || !header.matches("savorsync,\\s*ss\\.[0-9a-f-]{36}")) return false;
        Ticket ticket=pending.remove(header.split(",")[1].trim());
        if(ticket==null || !ticket.until.isAfter(Instant.now()) || !valid(ticket.access)) return false;
        request.setAttribute(ATTRIBUTE,ticket.access);
        SecurityContextHolder.getContext().setAuthentication(ticket.access.auth);
        return true;
    }

    private boolean valid(Access a) {
        if(!a.expiry.isAfter(Instant.now())) return false;
        String sql=a.staff
            ? "SELECT COUNT(*) FROM sesiones_empleado s JOIN empleados u ON s.empleado_id=u.id WHERE u.cargo=?"
            : "SELECT COUNT(*) FROM sesiones_cliente s JOIN clientes u ON s.cliente_id=u.id WHERE u.rol=?";
        return db.queryForObject(sql+" AND u.id=? AND s.session_token=? AND s.activa=1 AND s.expires_at>CURRENT_TIMESTAMP AND u.is_active=1 AND u.email_verified=1",
                Integer.class,a.role,a.auth.getName(),a.fingerprint)==1;
    }

    @GetMapping
    public void connect(HttpServletRequest request,HttpServletResponse response) throws Exception {
        Access access=(Access)request.getAttribute(ATTRIBUTE);
        if(access==null || !access.auth.getName().equals(request.getUserPrincipal().getName()))
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED);
        var container=(ServerContainer)request.getServletContext().getAttribute(ServerContainer.class.getName());
        if(container==null) throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE);
        var config=ServerEndpointConfig.Builder.create(Listener.class,"/api/v1/sync")
            .subprotocols(List.of("savorsync")).configurator(new ServerEndpointConfig.Configurator(){
                @Override public <T> T getEndpointInstance(Class<T> type) {
                    return type.cast(new Listener(access));
                }
            }).build();
        container.upgradeHttpToWebSocket(request,response,config,Map.of());
    }

    public final class Listener extends Endpoint {
        private final Access access;
        Listener(Access access){this.access=access;}
        @Override public void onOpen(Session s,EndpointConfig cfg){
            s.setMaxTextMessageBufferSize(64);
            s.setMaxIdleTimeout(90000);
            s.getAsyncRemote().setSendTimeout(3000);
            s.addMessageHandler(String.class,text->{if(!"ping".equals(text)) disconnect(s);});
            connections.put(s,access);
        }
        @Override public void onClose(Session s,CloseReason reason){forget(s);}
        @Override public void onError(Session s,Throwable error){disconnect(s);}
    }

    private void forget(Session s){connections.remove(s);views.remove(s);}
    private void disconnect(Session s){
        forget(s);
        try{s.close();}catch(Exception ignored){ /* peer already gone */ }
    }

    // Small local demo. Observe only committed rows, scoped to the viewer.
    // No resource identifiers, counts or signatures are sent to the browser.
    private String view(Access a) {
        String id=a.auth.getName();
        String staff="""
            SELECT CONCAT_WS(':',
             (SELECT BIT_XOR(CRC32(CONCAT(COALESCE(evento,id),leida,archivada))) FROM notificaciones_empleado WHERE empleado_id=?),
             (SELECT BIT_XOR(CRC32(CONCAT(id,estado))) FROM reportes_contenido),
             (SELECT BIT_XOR(CRC32(CONCAT(id,estado))) FROM pqrs),
             (SELECT BIT_XOR(CRC32(CONCAT(id,estado))) FROM restaurantes))
            """;
        if(a.staff) return db.queryForObject(staff,String.class,id);
        String sql="""
            WITH me AS (SELECT id FROM clientes WHERE id=?)
            SELECT CONCAT_WS(':',
             (SELECT BIT_XOR(CRC32(CONCAT(COALESCE(evento,id),leida,archivada))) FROM notificaciones_cliente WHERE cliente_id=me.id),
             (SELECT BIT_XOR(CRC32(CONCAT(solicitante,destino))) FROM solicitudes_seguimiento WHERE solicitante=me.id OR destino=me.id),
             (SELECT BIT_XOR(CRC32(id)) FROM seguidores WHERE seguidor_id=me.id OR seguido_id=me.id),
             (SELECT BIT_XOR(CRC32(CONCAT(id,estado))) FROM pqrs WHERE cliente_id=me.id),
             (SELECT BIT_XOR(CRC32(CONCAT(eq.restaurante_id,eq.cliente_id,eq.estado,eq.permiso,eq.cargo)))
                FROM equipo_restaurante eq JOIN restaurantes local_r ON local_r.id=eq.restaurante_id
                WHERE eq.cliente_id=me.id OR local_r.owner_id=me.id),
             (SELECT BIT_XOR(CRC32(CONCAT_WS(',',r.id,r.estado,r.ingreso_at))) FROM reservas r JOIN restaurantes t ON t.id=r.restaurante_id
               WHERE r.cliente_id=me.id OR t.owner_id=me.id),
             (SELECT BIT_XOR(CRC32(CONCAT_WS(',',id,estado,nombre,direccion,image_url,aforo,updated_at))) FROM restaurantes
               WHERE owner_id=me.id OR (estado='activo' AND deactivated_at IS NULL)),
             (SELECT BIT_XOR(CRC32(CONCAT_WS(',',m.id,m.nombre,m.disponible,m.precio,m.updated_at))) FROM menu_restaurante m
               JOIN restaurantes t ON m.restaurante_id=t.id WHERE t.owner_id=me.id OR (t.estado='activo' AND t.deactivated_at IS NULL AND m.disponible)),
             (SELECT BIT_XOR(CRC32(CONCAT_WS(',',p.id,p.activa,p.updated_at,p.desactivada_at,p.retirada_at))) FROM promociones_restaurante p
               JOIN restaurantes t ON t.id=p.restaurante_id WHERE t.owner_id=me.id OR (t.estado='activo' AND t.deactivated_at IS NULL AND p.activa)),
             (SELECT BIT_XOR(CRC32(CONCAT_WS(',',c.id,c.username,c.private_account,IF(c.private_account=0 OR c.id=me.id OR EXISTS
               (SELECT 1 FROM seguidores f WHERE f.seguido_id=c.id AND f.seguidor_id=me.id),CONCAT_WS(',',c.full_name,c.bio,c.avatar_url),''))))
               FROM clientes c WHERE c.is_active AND c.email_verified),
             (SELECT BIT_XOR(CRC32(CONCAT_WS(',',p.id,p.contenido,p.calificacion,p.conteo_likes,p.conteo_comentarios,p.updated_at)))
               FROM publicaciones p JOIN clientes c ON c.id=p.cliente_id
               WHERE p.deleted_at IS NULL AND c.is_active AND c.email_verified AND (c.id=me.id OR
               (p.estado='publicada' AND p.es_publica AND (NOT c.private_account OR EXISTS
               (SELECT 1 FROM seguidores f WHERE f.seguido_id=c.id AND f.seguidor_id=me.id))))),
             (SELECT COALESCE(SUM(a.visitas_perfil),0) FROM analiticas_restaurante a JOIN restaurantes r ON r.id=a.restaurante_id
              WHERE r.owner_id=me.id)) FROM me
            """;
        return db.queryForObject(sql,String.class,id);
    }

    @Scheduled(fixedDelay=2500)
    public void tick(){
        pending.values().removeIf(t->!t.until.isAfter(Instant.now()));
        connections.forEach((s,a)->{
            try{
                if(!s.isOpen() || !valid(a)){disconnect(s);return;}
                String signature=view(a);
                String previous=views.put(s,signature);
                if(!signature.equals(previous))
                    s.getAsyncRemote().sendText(previous==null?"ready":"refresh",result->{if(!result.isOK())disconnect(s);});
            }catch(RuntimeException unavailable){disconnect(s);}
        });
    }
}
