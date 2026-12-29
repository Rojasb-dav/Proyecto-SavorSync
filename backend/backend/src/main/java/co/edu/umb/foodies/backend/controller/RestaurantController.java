package co.edu.umb.foodies.backend.controller;

import co.edu.umb.foodies.backend.model.MenuItem;
import co.edu.umb.foodies.backend.model.Restaurant;
import co.edu.umb.foodies.backend.repository.MenuItemRepository;
import co.edu.umb.foodies.backend.repository.RestaurantRepository;
import co.edu.umb.foodies.backend.repository.UserRepository;
import co.edu.umb.foodies.backend.model.User;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDateTime;
import java.util.List;

@RestController
@RequestMapping("/api/v1/restaurants")
@RequiredArgsConstructor
public class RestaurantController {

    private final RestaurantRepository restaurantRepository;
    private final MenuItemRepository menuItemRepository;
    private final co.edu.umb.foodies.backend.service.CloudinaryAssetRegistry assets;

    private void attach(Restaurant r,String url) {
        if (url!=null && (url.length()>500 || !assets.attachIfOwned("client",r.getOwnerId(),url,"restaurant",r.getId())))
            throw new ResponseStatusException(HttpStatus.FORBIDDEN);
    }

    private void validateItem(MenuItem item) {
        if(item.getName()==null || item.getName().isBlank() || item.getName().length()>100 ||
           item.getPrice()==null || item.getPrice().signum()<0 || item.getPrice().scale()>2 ||
           item.getPrice().precision()-item.getPrice().scale()>8 || item.getCategory()!=null && item.getCategory().length()>50)
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
    }
    private final UserRepository userRepository;
    private final co.edu.umb.foodies.backend.service.DeliveryEvents delivery;
    private final org.springframework.jdbc.core.JdbcTemplate db;

    @GetMapping
    public ResponseEntity<List<Restaurant>> getAllRestaurants(HttpServletRequest request) {
        if (request.isUserInRole("MODERADOR") || request.isUserInRole("ADMIN_SISTEMA")) {
            return ResponseEntity.ok(withReviews(restaurantRepository.findAll().stream().filter(r -> r.getDeactivatedAt() == null).toList()));
        }
        if (request.isUserInRole("RESTAURANT_ADMIN")) {
            return ResponseEntity.ok(withReviews(restaurantRepository.findByStatusOrOwnerId(
                    Restaurant.RestaurantStatus.activo, request.getUserPrincipal().getName())
                    .stream().filter(r -> r.getDeactivatedAt() == null).toList()));
        }
        return ResponseEntity.ok(withReviews(restaurantRepository.findByStatus(Restaurant.RestaurantStatus.activo)
                .stream().filter(r -> r.getDeactivatedAt() == null).toList()));
    }

    private List<Restaurant> withReviews(List<Restaurant> rows) {
        if (rows.isEmpty()) return rows;
        var stats = restaurantRepository.reviewStats(rows.stream().map(Restaurant::getId).toList()).stream()
                .collect(java.util.stream.Collectors.toMap(RestaurantRepository.ReviewStats::getRestaurantId, s -> s));
        for (Restaurant row : rows) {
            var s = stats.get(row.getId());
            row.setReviewsCount(s == null ? 0 : s.getReviewCount().intValue());
            row.setRatingAverage(java.math.BigDecimal.valueOf(s == null || s.getMeanRating() == null ? 0 : s.getMeanRating())
                    .setScale(2, java.math.RoundingMode.HALF_UP));
        }
        return rows;
    }

    @GetMapping("/{id}")
    public ResponseEntity<Restaurant> getRestaurantById(@PathVariable String id, HttpServletRequest request) {
        return restaurantRepository.findById(id).filter(restaurant -> canView(restaurant, request))
                .map(r -> ResponseEntity.ok(withReviews(List.of(r)).get(0)))
                .orElse(ResponseEntity.notFound().build());
    }

    @Transactional
    @PostMapping
    public ResponseEntity<Restaurant> createRestaurant(@RequestBody Restaurant restaurant, HttpServletRequest request) {
        restaurant.setId(null);
        restaurant.setOwnerId(requireEligibleOwner(request.getUserPrincipal().getName()).getId());
        restaurant.setCreatedAt(null);
        restaurant.setStatus(Restaurant.RestaurantStatus.pendiente);
        requireRestaurantFields(restaurant);
        restaurant.setRatingAverage(null);
        restaurant.setReviewsCount(null);
        var saved=restaurantRepository.saveAndFlush(restaurant);
        attach(saved,saved.getImageUrl());
        db.update("""
            INSERT INTO notificaciones_empleado(id,empleado_id,tipo,titulo,mensaje,canal,recurso,recurso_id)
            SELECT UUID(),id,'nuevo_restaurante','Nuevo establecimiento','Revisa la bandeja de aprobación','in_app','restaurant',?
            FROM empleados WHERE is_active AND email_verified
            """,saved.getId());
        return ResponseEntity.status(HttpStatus.CREATED).body(saved);
    }

    @Transactional
    @PutMapping("/{id}")
    public ResponseEntity<Restaurant> updateRestaurant(@PathVariable String id, @RequestBody Restaurant body, HttpServletRequest request) {
        Restaurant r = requireEditableRestaurant(id, request);
        if (body.getImageUrl()!=null && !body.getImageUrl().equals(r.getImageUrl())) {
            attach(r,body.getImageUrl());
            r.setImageUrl(body.getImageUrl());
        }
        if (body.getName() != null) r.setName(body.getName());
        if (body.getDescription() != null) r.setDescription(body.getDescription());
        if (body.getAddress() != null) r.setAddress(body.getAddress());
        if (body.getCity() != null) r.setCity(body.getCity());
        if (body.getPhone() != null) r.setPhone(body.getPhone());
        if (body.getEmail() != null) r.setEmail(body.getEmail());
        if (body.getWebsite() != null) r.setWebsite(body.getWebsite());
        if (body.getCategory() != null) r.setCategory(body.getCategory());
        if (body.getPriceRange() != null) r.setPriceRange(body.getPriceRange());
        if (body.getLatitude() != null) r.setLatitude(body.getLatitude());
        if (body.getLongitude() != null) r.setLongitude(body.getLongitude());
        if(r.getStatus()==Restaurant.RestaurantStatus.borrador && request.isUserInRole("RESTAURANT_ADMIN"))
            r.setStatus(Restaurant.RestaurantStatus.pendiente);
        requireRestaurantFields(r);
        return ResponseEntity.ok(r);
    }

    @Transactional
    @PutMapping("/{id}/status")
    public ResponseEntity<Restaurant> updateStatus(@PathVariable String id, @RequestBody Restaurant body,
                                                    HttpServletRequest request) {
        Restaurant.RestaurantStatus status = body.getStatus();
        if (status == null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Estado no especificado");
        }
        if (status == Restaurant.RestaurantStatus.activo) {
            // Use the same account-before-restaurant lock order as account deactivation.
            String ownerId = restaurantRepository.findOwnerId(id)
                    .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Restaurante no encontrado"));
            requireEligibleOwner(ownerId);
        }
        Restaurant restaurant = lockRestaurant(id);
        requireNotDeactivated(restaurant);
        var old=restaurant.getStatus();
        if(old==null||old==status)throw new ResponseStatusException(HttpStatus.CONFLICT,"Ya se registró esta decisión");
        String action=switch(old){
            case pendiente -> status==Restaurant.RestaurantStatus.activo?"aprobacion":status==Restaurant.RestaurantStatus.borrador?"rechazo":null;
            case activo -> status==Restaurant.RestaurantStatus.suspendido?"suspension":null;
            case suspendido -> status==Restaurant.RestaurantStatus.activo?"reactivacion":null;
            default -> null;
        };
        if(action==null)throw new ResponseStatusException(HttpStatus.CONFLICT);
        if(action.equals("aprobacion") && db.queryForList("SELECT restaurante_id FROM documentos_local WHERE restaurante_id=?",String.class,id).isEmpty())
            throw new ResponseStatusException(HttpStatus.CONFLICT,"Falta la documentación legal: razón social, NIT e imagen del documento.");
        String reason=body.getDecisionReason()==null?"":body.getDecisionReason().trim();
        if(reason.length()>500 || reason.isEmpty()&&!action.equals("aprobacion")) throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
        db.update("INSERT INTO decisiones_local(restaurante_id,empleado_id,anterior,decision,motivo) VALUES(?,?,?,?,?)",
            id,request.getUserPrincipal().getName(),old.name(),action,reason.isEmpty()?"Solicitud aprobada":reason);
        if(status==Restaurant.RestaurantStatus.activo)
            delivery.queue(co.edu.umb.foodies.backend.service.DeliveryEvents.Kind.APPROVAL,restaurant.getOwnerId(),id);
        if(status!=restaurant.getStatus() && status==Restaurant.RestaurantStatus.activo)
            db.update("INSERT INTO notificaciones_cliente(id,cliente_id,tipo,titulo,mensaje,canal,recurso,recurso_id) VALUES(UUID(),?,'moderacion',?,?,'in_app','approval',?)",restaurant.getOwnerId(),
                action.equals("aprobacion")?"Establecimiento aprobado":"Establecimiento reactivado",
                restaurant.getName()+(action.equals("aprobacion")?" ya está publicado y puede recibir reservas.":" volvió a estar publicado y puede recibir reservas."),id);
        else db.update("""
            INSERT INTO notificaciones_cliente(id,cliente_id,tipo,titulo,mensaje,canal,recurso,recurso_id)
            VALUES(UUID(),?,'moderacion',?,?,'in_app','restaurant',?)
            """,restaurant.getOwnerId(),action.equals("rechazo")?"Solicitud devuelta":"Establecimiento suspendido",reason,id);
        restaurant.setStatus(status);
        if (action.equals("aprobacion") && restaurant.getApprovedAt()==null && restaurant.getApprovedBy()==null) {
            restaurant.setApprovedBy(request.getUserPrincipal().getName());
            restaurant.setApprovedAt(LocalDateTime.now());
        }
        return ResponseEntity.ok(restaurant);
    }

    @Transactional
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> deleteRestaurant(@PathVariable String id, HttpServletRequest request) {
        if (request.isUserInRole("RESTAURANT_ADMIN")) {
            requireEligibleOwner(request.getUserPrincipal().getName());
        }
        Restaurant restaurant = lockRestaurant(id);
        if (!request.isUserInRole("ADMIN_SISTEMA") && !isOwner(restaurant, request)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "No puedes desactivar este restaurante");
        }

        if (restaurant.getDeactivatedAt() == null) {
            if(request.isUserInRole("ADMIN_SISTEMA"))
                db.update("INSERT INTO decisiones_local(restaurante_id,empleado_id,anterior,decision,motivo) VALUES(?,?,?,'desactivacion','Retiro administrativo')",id,request.getUserPrincipal().getName(),restaurant.getStatus().name());
            restaurant.setDeactivatedAt(LocalDateTime.now());
            restaurant.setStatus(Restaurant.RestaurantStatus.suspendido);
        }
        return ResponseEntity.noContent().build();
    }

    @GetMapping("/{id}/menu")
    public ResponseEntity<List<MenuItem>> getMenu(@PathVariable String id, HttpServletRequest request) {
        Restaurant restaurant = restaurantRepository.findById(id).filter(r -> canView(r, request))
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Restaurante no encontrado"));
        var items = menuItemRepository.findByRestaurantId(id);
        if (isOwner(restaurant,request) || request.isUserInRole("ADMIN_SISTEMA") || request.isUserInRole("MODERADOR"))
            return ResponseEntity.ok(items);
        return ResponseEntity.ok(items.stream().filter(item -> Boolean.TRUE.equals(item.getIsAvailable())).toList());
    }

    @Transactional
    @PostMapping("/{id}/menu")
    public ResponseEntity<MenuItem> createMenuItem(@PathVariable String id, @RequestBody MenuItem item,
                                                   HttpServletRequest request) {
        Restaurant restaurant=requireEditableRestaurant(id, request);
        validateItem(item);
        attach(restaurant,item.getImageUrl());
        item.setId(null);
        item.setCreatedAt(null);
        item.setRestaurantId(id);
        return ResponseEntity.status(HttpStatus.CREATED).body(menuItemRepository.save(item));
    }

    @Transactional
    @PutMapping("/{id}/menu/{itemId}")
    public ResponseEntity<MenuItem> updateMenuItem(@PathVariable String id, @PathVariable String itemId, @RequestBody MenuItem body, HttpServletRequest request) {
        Restaurant restaurant=requireEditableRestaurant(id, request);
        return menuItemRepository.findById(itemId).filter(item -> item.getRestaurantId().equals(id)).map(item -> {
            if (body.getName() != null) item.setName(body.getName());
            if (body.getDescription() != null) item.setDescription(body.getDescription());
            if (body.getCategory() != null) item.setCategory(body.getCategory());
            if (body.getPrice() != null) item.setPrice(body.getPrice());
            if (body.getIsAvailable() != null) item.setIsAvailable(body.getIsAvailable());
            if (body.getOrder() != null) item.setOrder(body.getOrder());
            validateItem(item);
            if(body.getImageUrl()!=null && !body.getImageUrl().equals(item.getImageUrl())) {
                attach(restaurant,body.getImageUrl());
                item.setImageUrl(body.getImageUrl());
            }
            return ResponseEntity.ok(menuItemRepository.save(item));
        }).orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Plato no encontrado"));
    }

    @Transactional
    @DeleteMapping("/{id}/menu/{itemId}")
    public ResponseEntity<Void> deleteMenuItem(@PathVariable String id, @PathVariable String itemId, HttpServletRequest request) {
        requireEditableRestaurant(id, request);
        MenuItem item = menuItemRepository.findById(itemId).filter(i -> i.getRestaurantId().equals(id))
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Plato no encontrado"));
        menuItemRepository.delete(item);
        return ResponseEntity.noContent().build();
    }

    private boolean canView(Restaurant restaurant, HttpServletRequest request) {
        return restaurant.getDeactivatedAt() == null
                && (restaurant.getStatus() == Restaurant.RestaurantStatus.activo
                    || isOwner(restaurant, request)
                    || request.isUserInRole("MODERADOR")
                    || request.isUserInRole("ADMIN_SISTEMA"));
    }

    private User requireEligibleOwner(String id) {
        return userRepository.findByIdForUpdate(id)
                .filter(user -> user.getRole() == User.Role.restaurant_admin
                        && Boolean.TRUE.equals(user.getIsActive())
                        && Boolean.TRUE.equals(user.getEmailVerified()))
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.FORBIDDEN, "Propietario no habilitado"));
    }

    private Restaurant requireEditableRestaurant(String id, HttpServletRequest request) {
        requireEligibleOwner(request.getUserPrincipal().getName());
        Restaurant restaurant = lockRestaurant(id);
        if (!isOwner(restaurant, request)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "No puedes modificar este restaurante");
        }
        requireNotDeactivated(restaurant);
        return restaurant;
    }

    private Restaurant lockRestaurant(String id) {
        return restaurantRepository.findByIdForUpdate(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Restaurante no encontrado"));
    }

    private static void requireNotDeactivated(Restaurant restaurant) {
        if (restaurant.getDeactivatedAt() != null) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "El restaurante está desactivado");
        }
    }

    private static void requireRestaurantFields(Restaurant restaurant) {
        if (restaurant.getName() == null || restaurant.getName().isBlank()
                || restaurant.getAddress() == null || restaurant.getAddress().isBlank()
                || restaurant.getCategory() == null || restaurant.getCategory().isBlank()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Nombre, dirección y categoría son obligatorios");
        }
    }

    private boolean isOwner(Restaurant restaurant, HttpServletRequest request) {
        return request.isUserInRole("RESTAURANT_ADMIN")
                && request.getUserPrincipal().getName().equals(restaurant.getOwnerId());
    }
}
