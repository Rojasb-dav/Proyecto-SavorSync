-- Sin aforos, consentimientos ni membresías implícitos. UTC para instantes.
ALTER TABLE restaurantes ADD COLUMN aforo SMALLINT UNSIGNED NULL,
    ADD CONSTRAINT ck_aforo CHECK (aforo BETWEEN 1 AND 9999);

ALTER TABLE reservas
    ADD COLUMN codigo_ingreso CHAR(20) CHARACTER SET ascii COLLATE ascii_bin NULL,
    ADD COLUMN ingreso_at DATETIME(6) NULL,
    ADD COLUMN ingreso_por CHAR(36) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NULL,
    ADD CONSTRAINT fk_ingreso_actor FOREIGN KEY (ingreso_por) REFERENCES clientes(id),
    ADD CONSTRAINT ck_ingreso_actor CHECK ((ingreso_at IS NULL) = (ingreso_por IS NULL)),
    ADD UNIQUE KEY uk_codigo_ingreso (codigo_ingreso),
    ADD INDEX ix_reservas_franja (restaurante_id, fecha_reserva, hora_reserva, estado);
UPDATE reservas SET codigo_ingreso=HEX(RANDOM_BYTES(10))
    WHERE estado IN ('pendiente','confirmada') AND codigo_ingreso IS NULL;

ALTER TABLE clientes ADD COLUMN terminos_version VARCHAR(32) NULL,
    ADD COLUMN terminos_at DATETIME(6) NULL,
    ADD CONSTRAINT ck_terminos CHECK ((terminos_at IS NULL) = (terminos_version IS NULL));

CREATE TABLE consentimiento_analitica (
    cliente_id CHAR(36) PRIMARY KEY,
    edad ENUM('18-24','25-34','35-49','50+') NULL,
    zona ENUM('Norte','Sur','Oriente','Occidente','Centro') NULL,
    genero ENUM('Mujer','Hombre','Otro') NULL,
    aceptado_at DATETIME(6) NOT NULL,
    FOREIGN KEY (cliente_id) REFERENCES clientes(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE equipo_restaurante (
    restaurante_id CHAR(36) NOT NULL,
    cliente_id CHAR(36) NOT NULL,
    cargo VARCHAR(60) NOT NULL,
    permiso ENUM('agenda','recepcion') NOT NULL,
    estado ENUM('invitado','activo','inactivo') NOT NULL,
    PRIMARY KEY(restaurante_id,cliente_id),
    KEY ix_equipo_usuario(cliente_id,estado),
    FOREIGN KEY(restaurante_id) REFERENCES restaurantes(id),
    FOREIGN KEY(cliente_id) REFERENCES clientes(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE bitacora_equipo (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    restaurante_id CHAR(36) NOT NULL,
    cliente_id CHAR(36) NOT NULL,
    actor_id CHAR(36) NOT NULL,
    accion VARCHAR(96) NOT NULL,
    fecha TIMESTAMP(6) DEFAULT CURRENT_TIMESTAMP(6),
    FOREIGN KEY(restaurante_id) REFERENCES restaurantes(id),
    FOREIGN KEY(cliente_id) REFERENCES clientes(id),
    FOREIGN KEY(actor_id) REFERENCES clientes(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

ALTER TABLE acciones_moderacion MODIFY accion
    ENUM('aprobado','oculto','eliminado','advertido','baneado','escalado') NOT NULL;

CREATE TABLE sanciones_cliente (
    reporte_id CHAR(36) PRIMARY KEY,
    cliente_id CHAR(36) NOT NULL,
    empleado_id CHAR(36) NOT NULL,
    desde DATETIME(6) NOT NULL,
    hasta DATETIME(6) NOT NULL,
    finalizada_at DATETIME(6) NULL,
    CHECK (hasta>desde),
    KEY ix_sancion_vencimiento(finalizada_at,hasta),
    FOREIGN KEY(reporte_id) REFERENCES reportes_contenido(id),
    FOREIGN KEY(cliente_id) REFERENCES clientes(id),
    FOREIGN KEY(empleado_id) REFERENCES empleados(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE historial_respuesta (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    publicacion_id CHAR(36) NOT NULL,
    autor_id CHAR(36) NOT NULL,
    respuesta TEXT NOT NULL,
    fecha TIMESTAMP(6) DEFAULT CURRENT_TIMESTAMP(6),
    FOREIGN KEY(publicacion_id) REFERENCES publicaciones(id),
    FOREIGN KEY(autor_id) REFERENCES clientes(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
