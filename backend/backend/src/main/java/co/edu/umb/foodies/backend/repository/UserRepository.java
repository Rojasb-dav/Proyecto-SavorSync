package co.edu.umb.foodies.backend.repository;

import co.edu.umb.foodies.backend.model.User;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.Optional;

@Repository
public interface UserRepository extends JpaRepository<User, String> {
    @Query(value="SELECT COUNT(*) FROM sanciones_cliente WHERE cliente_id=:id AND finalizada_at IS NULL",nativeQuery=true)
    int pendingSanctions(@Param("id") String id);

    @org.springframework.data.jpa.repository.Modifying
    @Query(value="UPDATE clientes SET bloqueo_temporal=0 WHERE id=:id",nativeQuery=true)
    void keepInactive(@Param("id") String id);

    Optional<User> findByEmail(String email);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select u from User u where u.email = :email")
    Optional<User> findByEmailForUpdate(@Param("email") String email);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select u from User u where u.id = :id")
    Optional<User> findByIdForUpdate(@Param("id") String id);
    Optional<User> findByUsername(String username);
    boolean existsByEmail(String email);
    boolean existsByUsername(String username);
    void deleteByUsername(String username);
    void deleteByEmail(String email);
}
