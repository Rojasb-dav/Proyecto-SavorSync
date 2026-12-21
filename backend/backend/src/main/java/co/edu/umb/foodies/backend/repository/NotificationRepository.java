package co.edu.umb.foodies.backend.repository;

import co.edu.umb.foodies.backend.model.Notification;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface NotificationRepository extends JpaRepository<Notification, String> {
    List<Notification> findByClienteId(String clienteId);

    @org.springframework.data.jpa.repository.Modifying
    @org.springframework.data.jpa.repository.Query(value="""
        INSERT INTO notificaciones_empleado(id,empleado_id,tipo,titulo,mensaje,canal,recurso,recurso_id)
        SELECT UUID(),id,'nueva_pqrs','Nueva PQRS','Hay un nuevo radicado en la bandeja','in_app','pqrs',?1
        FROM empleados WHERE is_active=1 AND email_verified=1
        """, nativeQuery=true)
    void notifyStaffOfCase(String id);
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<Notification> findByIdAndClienteId(String id, String clienteId);
}
