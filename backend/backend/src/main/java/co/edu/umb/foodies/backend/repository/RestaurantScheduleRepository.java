package co.edu.umb.foodies.backend.repository;

import co.edu.umb.foodies.backend.model.RestaurantSchedule;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;

@Repository
public interface RestaurantScheduleRepository extends JpaRepository<RestaurantSchedule, String> {
    // -1 no exception, 0 closed, 1 open. A dated exception overrides the weekly slot.
    @org.springframework.data.jpa.repository.Query(value="""
        SELECT COALESCE(MAX(IF(cerrado=0 AND :time BETWEEN hora_apertura AND hora_cierre,1,0)),-1)
        FROM horarios_especiales WHERE restaurante_id=:id AND fecha=:date
        """,nativeQuery=true)
    Integer special(String id,java.time.LocalDate date,java.time.LocalTime time);

    Optional<RestaurantSchedule> findByRestaurantIdAndDayOfWeek(String restaurantId, Integer dayOfWeek);
}
