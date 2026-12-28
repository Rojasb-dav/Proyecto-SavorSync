-- No inferir el motivo de bloqueos anteriores a V11.
ALTER TABLE clientes ADD COLUMN bloqueo_temporal BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE sanciones_cliente
    ADD COLUMN levantada_por CHAR(36) NULL,
    ADD COLUMN motivo_cierre VARCHAR(500) NULL,
    ADD CONSTRAINT fk_levanta FOREIGN KEY (levantada_por) REFERENCES empleados(id),
    ADD CONSTRAINT ck_levanta CHECK (levantada_por IS NULL OR
        (finalizada_at IS NOT NULL AND motivo_cierre IS NOT NULL AND CHAR_LENGTH(TRIM(motivo_cierre))>0));

CREATE TABLE decisiones_local (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    restaurante_id CHAR(36) NOT NULL,
    empleado_id CHAR(36) NOT NULL,
    anterior VARCHAR(20) NOT NULL,
    decision ENUM('aprobacion','rechazo','suspension','reactivacion','desactivacion') NOT NULL,
    motivo VARCHAR(500) NOT NULL,
    fecha TIMESTAMP(6) DEFAULT CURRENT_TIMESTAMP(6),
    FOREIGN KEY (restaurante_id) REFERENCES restaurantes(id),
    FOREIGN KEY (empleado_id) REFERENCES empleados(id),
    KEY ix_decisiones_local (restaurante_id,fecha)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

ALTER TABLE notificaciones_cliente MODIFY tipo
    ENUM('like','comentario','seguidor','respuesta_resena','promocion','reserva','pqrs','equipo','moderacion') NOT NULL;
ALTER TABLE bitacora_equipo ADD COLUMN cargo VARCHAR(60) NULL, ADD COLUMN permiso VARCHAR(20) NULL;
