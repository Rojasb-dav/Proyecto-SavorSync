package co.edu.umb.foodies.backend.service;

import co.edu.umb.foodies.backend.dto.ReservationDTO;
import co.edu.umb.foodies.backend.model.Notification;
import co.edu.umb.foodies.backend.model.Reservation;
import co.edu.umb.foodies.backend.model.Restaurant;
import co.edu.umb.foodies.backend.model.RestaurantSchedule;
import co.edu.umb.foodies.backend.model.User;
import co.edu.umb.foodies.backend.repository.NotificationRepository;
import co.edu.umb.foodies.backend.repository.ReservationRepository;
import co.edu.umb.foodies.backend.repository.RestaurantRepository;
import co.edu.umb.foodies.backend.repository.RestaurantScheduleRepository;
import co.edu.umb.foodies.backend.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
public class ReservationService {

    private final ReservationRepository reservationRepository;
    private final RestaurantRepository restaurantRepository;
    private final UserRepository userRepository;
    private final RestaurantScheduleRepository restaurantScheduleRepository;
    private final NotificationRepository notificationRepository;
    private final DeliveryEvents delivery;

    @Transactional(readOnly = true)
    public List<ReservationDTO> getClientReservations(String clientId) {
        return reservationRepository.findByClienteId(clientId).stream().map(r -> {
            var dto=convertToDTO(r);
            if(r.getEstado()==Reservation.ReservationStatus.confirmada && r.getEnteredAt()==null &&
                    r.getFechaReserva().atTime(r.getHoraReserva()).plusMinutes(30)
                    .isAfter(LocalDateTime.now(java.time.ZoneId.of("America/Bogota"))))
                dto.setEntryCode(r.getEntryCode());
            return dto;
        }).toList();
    }

    @Transactional(readOnly = true)
    public List<ReservationDTO> getRestaurantReservations(String restaurantId, String ownerId) {
        requireRestaurantOwner(restaurantId, ownerId);
        return reservationRepository.findByRestaurantId(restaurantId).stream()
                .map(this::convertToDTO).collect(Collectors.toList());
    }

    @Transactional(readOnly = true)
    public List<ReservationDTO> getAllOwnerReservations(String ownerId) {
        return restaurantRepository.findAllByOwnerId(ownerId).stream()
                .flatMap(restaurant -> reservationRepository.findByRestaurantId(restaurant.getId()).stream())
                .map(this::convertToDTO).toList();
    }

    @Transactional
    public ReservationDTO createReservation(Reservation reservation, String clientId) {
        if (reservation.getRestaurantId() == null || reservation.getRestaurantId().isBlank()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Restaurante no especificado");
        }

        User client = userRepository.findByIdForUpdate(clientId)
                .filter(user -> user.getRole() == User.Role.foodie && Boolean.TRUE.equals(user.getIsActive())
                        && Boolean.TRUE.equals(user.getEmailVerified()))
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.FORBIDDEN,
                        "Solo una cuenta Foodie verificada puede reservar."));

        Restaurant restaurant = restaurantRepository.findByIdForUpdate(reservation.getRestaurantId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Restaurante no encontrado"));

        if (restaurant.getStatus() != Restaurant.RestaurantStatus.activo || restaurant.getDeactivatedAt() != null) {
            throw new BookingFailure(HttpStatus.CONFLICT,"VENUE_INACTIVE","El restaurante no está activo para recibir reservas");
        }

        if (reservation.getFechaReserva()==null || reservation.getHoraReserva()==null || !future(reservation)) {
            throw new BookingFailure(HttpStatus.BAD_REQUEST,"INVALID_TIME","Selecciona una fecha y hora futuras");
        }

        if (reservation.getNumPersonas() == null || reservation.getNumPersonas() < 1 || reservation.getNumPersonas() > 127) {
            throw new BookingFailure(HttpStatus.BAD_REQUEST,"PARTY_SIZE","La reserva debe ser para entre 1 y 127 personas");
        }

        int dayOfWeek = reservation.getFechaReserva().getDayOfWeek().getValue() % 7; // Domingo=0 en el modelo
        Integer special=restaurantScheduleRepository.special(restaurant.getId(),reservation.getFechaReserva(),reservation.getHoraReserva());
        if (Integer.valueOf(0).equals(special))
            throw new BookingFailure(HttpStatus.CONFLICT,"SPECIAL_HOURS","El horario especial no permite esta reserva");
        RestaurantSchedule schedule = Integer.valueOf(1).equals(special) ? null :
                restaurantScheduleRepository.findByRestaurantIdAndDayOfWeek(restaurant.getId(), dayOfWeek).orElse(null);

        if (schedule != null) {
            if (Boolean.TRUE.equals(schedule.getIsClosed())) {
                throw new BookingFailure(HttpStatus.CONFLICT,"CLOSED_DAY","El restaurante se encuentra cerrado ese día");
            }
            if (schedule.getOpeningTime() != null && reservation.getHoraReserva().isBefore(schedule.getOpeningTime())) {
                throw new BookingFailure(HttpStatus.CONFLICT,"BEFORE_OPEN","La reserva es anterior al horario de apertura");
            }
            if (schedule.getClosingTime() != null && reservation.getHoraReserva().isAfter(schedule.getClosingTime())) {
                throw new BookingFailure(HttpStatus.CONFLICT,"AFTER_CLOSE","La reserva es posterior al horario de cierre");
            }
        }

        // The restaurant write lock serializes admission, capacity changes and bookings.
        var start = reservation.getHoraReserva().withMinute(0).withSecond(0).withNano(0);
        if(restaurant.getCapacity()!=null) {
            long used=reservationRepository.lockedSeats(restaurant.getId(),reservation.getFechaReserva(),
                    start,start.plusMinutes(59).plusSeconds(59)).stream().mapToLong(Number::longValue).sum();
            if(used+reservation.getNumPersonas()>restaurant.getCapacity())
                throw new BookingFailure(HttpStatus.CONFLICT,"CAPACITY_EXCEEDED","Sin cupos suficientes en esta hora",Math.max(0L,restaurant.getCapacity()-used));
        }
        byte[] reference=new byte[10];
        new java.security.SecureRandom().nextBytes(reference);
        reservation.setEntryCode(java.util.HexFormat.of().withUpperCase().formatHex(reference));
        reservation.setId(UUID.randomUUID().toString());
        reservation.setClienteId(clientId);
        reservation.setEstado(Reservation.ReservationStatus.pendiente);
        reservation.setCreatedAt(null);

        Reservation saved = reservationRepository.save(reservation);
        delivery.queue(DeliveryEvents.Kind.BOOKING,restaurant.getOwnerId(),saved.getId());

        notificationRepository.save(Notification.builder()
                .id(UUID.randomUUID().toString())
                .clienteId(restaurant.getOwnerId()).resource("reservation").resourceId(saved.getId())
                .type(Notification.NotificationType.reserva)
                .title("Nueva solicitud de reserva")
                .body(client.getFullName() + " ha solicitado una mesa para " + saved.getNumPersonas()
                        + (saved.getNumPersonas() == 1 ? " persona" : " personas") + " el " + when(saved))
                .read(false)
                .channel(Notification.Channel.in_app)
                .createdAt(LocalDateTime.now())
                .build());

        return convertToDTO(saved);
    }

    /** Fecha y hora de la cita como se leen en la app: 29/12/2026, 1:00 p. m. */
    static String when(Reservation r) {
        var time = r.getHoraReserva();
        int hour = time.getHour() % 12 == 0 ? 12 : time.getHour() % 12;
        return String.format("%1$td/%1$tm/%1$tY, %2$d:%3$02d %4$s", r.getFechaReserva(), hour, time.getMinute(),
                time.getHour() < 12 ? "a. m." : "p. m.");
    }

    private boolean future(Reservation r) {
        return r.getFechaReserva().atTime(r.getHoraReserva())
                .isAfter(LocalDateTime.now(java.time.ZoneId.of("America/Bogota")));
    }

    @Transactional
    public ReservationDTO cancelOwn(String id, String actor) {
        return change(id, Reservation.ReservationStatus.cancelada, actor, true);
    }

    @Transactional
    public ReservationDTO updateStatus(String id, Reservation.ReservationStatus next, String actor) {
        return change(id,next,actor,false);
    }

    private ReservationDTO change(String id, Reservation.ReservationStatus next, String actor, boolean customer) {
        if (next == null) throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Estado inválido");
        userRepository.findByIdForUpdate(actor)
                .filter(u -> u.getRole()==(customer ? User.Role.foodie : User.Role.restaurant_admin)
                        && Boolean.TRUE.equals(u.getIsActive()) && Boolean.TRUE.equals(u.getEmailVerified()))
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.FORBIDDEN));
        java.util.function.Supplier<ResponseStatusException> missing =
                () -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Reserva no disponible");
        String restaurantId = reservationRepository.findRestaurantId(id).orElseThrow(missing);
        Restaurant restaurant = restaurantRepository.findByIdForUpdate(restaurantId).orElseThrow(missing);
        Reservation r = reservationRepository.findByIdForUpdate(id).orElseThrow(missing);
        if (!restaurantId.equals(r.getRestaurantId()) ||
                !(customer ? actor.equals(r.getClienteId()) : actor.equals(restaurant.getOwnerId()))) throw missing.get();
        var previous = r.getEstado();
        boolean pending = previous == Reservation.ReservationStatus.pendiente;
        boolean confirmed = previous == Reservation.ReservationStatus.confirmada;
        boolean upcoming = future(r);
        boolean eligible = switch(next) {
            case cancelada -> (pending || confirmed) && upcoming && r.getEnteredAt()==null;
            case confirmada -> !customer && pending && upcoming && restaurant.getDeactivatedAt()==null;
            case completada -> !customer && confirmed && !upcoming;
            default -> false;
        };
        if (!eligible) throw new ResponseStatusException(HttpStatus.CONFLICT, "Estado o plazo de reserva no válido");
        r.setEstado(next);
        String recipient = customer ? restaurant.getOwnerId() : r.getClienteId();
        delivery.queue(DeliveryEvents.Kind.BOOKING,recipient,id);
        notificationRepository.save(Notification.builder().clienteId(recipient)
                .resource("reservation").resourceId(id).type(Notification.NotificationType.reserva)
                .title(customer ? "Reserva cancelada por el foodie" : "Estado de reserva actualizado")
                .body(restaurant.getName()+" · "+when(r)+" · "+next)
                .build());
        return convertToDTO(r);
    }

    private ReservationDTO convertToDTO(Reservation r) {
        Restaurant rest = (r.getRestaurantId() != null) ? restaurantRepository.findById(r.getRestaurantId()).orElse(null) : null;
        User user = (r.getClienteId() != null) ? userRepository.findById(r.getClienteId()).orElse(null) : null;
        return ReservationDTO.from(r, rest, user);
    }

    private void requireRestaurantOwner(String restaurantId, String ownerId) {
        if (restaurantId == null || restaurantRepository.findById(restaurantId)
                .filter(r -> ownerId.equals(r.getOwnerId()))
                .isEmpty()) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "No puedes gestionar reservas de este restaurante");
        }
    }
}
