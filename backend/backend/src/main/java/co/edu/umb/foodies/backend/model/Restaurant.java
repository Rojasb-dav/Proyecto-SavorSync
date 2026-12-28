package co.edu.umb.foodies.backend.model;

import jakarta.persistence.*;
import lombok.*;
import com.fasterxml.jackson.annotation.JsonIgnore;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.UUID;

@Entity
@Table(name = "restaurantes")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Restaurant {

    @Transient
    @com.fasterxml.jackson.annotation.JsonProperty(access=com.fasterxml.jackson.annotation.JsonProperty.Access.WRITE_ONLY)
    private String decisionReason;

    public enum RestaurantStatus {
        borrador, pendiente, activo, suspendido
    }

    @Id
    @Column(length = 36, columnDefinition = "CHAR(36)", nullable = false, updatable = false)
    private String id;

    @Column(name = "owner_id", length = 36, columnDefinition = "CHAR(36)", nullable = false, updatable = false)
    private String ownerId;

    @Column(name = "nombre", nullable = false, length = 100)
    private String name;

    @Column(name = "descripcion", columnDefinition = "TEXT")
    private String description;

    @Column(name = "direccion", length = 255, nullable = false)
    private String address;

    @Column(name = "ciudad", length = 100, nullable = false)
    private String city;

    @Column(name = "latitud", precision = 10, scale = 8)
    private BigDecimal latitude;

    @Column(name = "longitud", precision = 11, scale = 8)
    private BigDecimal longitude;

    @Column(name = "telefono", length = 20)
    private String phone;

    @Column(name = "email", length = 191)
    private String email;

    @Column(name = "sitio_web", length = 255)
    private String website;

    @Column(name = "categoria", length = 50, nullable = false)
    private String category;

    @Column(name = "rango_precio", columnDefinition = "TINYINT")
    private Integer priceRange;

    @Column(name = "rating_promedio", precision = 3, scale = 2)
    private BigDecimal ratingAverage;

    @Column(name = "total_resenas")
    private Integer reviewsCount;

    @Enumerated(EnumType.STRING)
    @Column(name = "estado", columnDefinition = "ENUM('borrador','pendiente','activo','suspendido')")
    private RestaurantStatus status;

    @JsonIgnore
    @Column(name = "deactivated_at")
    private LocalDateTime deactivatedAt;

    @JsonIgnore
    @Column(name = "aprobado_por", columnDefinition = "CHAR(36)")
    private String approvedBy;

    @JsonIgnore
    @Column(name = "fecha_aprobacion")
    private LocalDateTime approvedAt;

    @Column(name = "created_at", updatable = false)
    private LocalDateTime createdAt;

    @Column(name = "updated_at")
    private LocalDateTime updatedAt;

    @Column(name="image_url",length=500)
    private String imageUrl;

    @com.fasterxml.jackson.annotation.JsonIgnore
    @Column(name="aforo",columnDefinition="smallint unsigned",insertable=false,updatable=false)
    private Integer capacity;

    @PrePersist
    public void prePersist() {
        if (id == null) id = UUID.randomUUID().toString();
        if (city == null) city = "Bogotá";
        if (priceRange == null) priceRange = 2;
        if (ratingAverage == null) ratingAverage = BigDecimal.valueOf(0.0);
        if (reviewsCount == null) reviewsCount = 0;
        if (status == null) status = RestaurantStatus.borrador;
        LocalDateTime now = LocalDateTime.now();
        if (createdAt == null) createdAt = now;
        updatedAt = now;
    }

    @PreUpdate
    public void preUpdate() {
        updatedAt = LocalDateTime.now();
    }
}
