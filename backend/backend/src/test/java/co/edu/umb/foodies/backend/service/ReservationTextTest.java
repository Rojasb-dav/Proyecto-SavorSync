package co.edu.umb.foodies.backend.service;

import co.edu.umb.foodies.backend.model.Reservation;
import org.junit.jupiter.api.Test;
import java.time.*;
import static org.assertj.core.api.Assertions.assertThat;

class ReservationTextTest {
    @Test void appointmentsReadLikeTheApp(){
        assertThat(at("13:00")).isEqualTo("29/12/2026, 1:00 p. m.");
        assertThat(at("00:05")).isEqualTo("29/12/2026, 12:05 a. m.");
        assertThat(at("12:30")).isEqualTo("29/12/2026, 12:30 p. m.");
    }
    private static String at(String hour){
        var booking=new Reservation();
        booking.setFechaReserva(LocalDate.of(2026,12,29));
        booking.setHoraReserva(LocalTime.parse(hour));
        return ReservationService.when(booking);
    }
}
