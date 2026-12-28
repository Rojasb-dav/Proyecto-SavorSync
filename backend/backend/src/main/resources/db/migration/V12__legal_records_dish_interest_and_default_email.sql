-- Aditiva. No aprueba, oculta ni completa datos de registros anteriores.

-- Expediente legal en tabla propia: la entidad pública de restaurantes no lo conoce.
CREATE TABLE documentos_local (
    restaurante_id CHAR(36) PRIMARY KEY,
    razon_social VARCHAR(150) NOT NULL,
    nit VARCHAR(12) NOT NULL,
    documento_url VARCHAR(500) NOT NULL,
    actualizado_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
    CONSTRAINT ck_documentos_local CHECK (CHAR_LENGTH(TRIM(razon_social))>0
        AND CHAR_LENGTH(TRIM(nit))>0 AND CHAR_LENGTH(TRIM(documento_url))>0),
    CONSTRAINT fk_documentos_local FOREIGN KEY (restaurante_id) REFERENCES restaurantes(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- La llave primaria garantiza una apertura por cliente, plato y día de Bogotá.
CREATE TABLE intereses_plato (
    cliente_id CHAR(36) NOT NULL,
    plato_id CHAR(36) NOT NULL,
    dia DATE NOT NULL,
    restaurante_id CHAR(36) NOT NULL,
    PRIMARY KEY (cliente_id,plato_id,dia),
    KEY ix_intereses_local (restaurante_id,dia,plato_id),
    CONSTRAINT fk_interes_cliente FOREIGN KEY (cliente_id) REFERENCES clientes(id),
    CONSTRAINT fk_interes_plato FOREIGN KEY (plato_id) REFERENCES menu_restaurante(id) ON DELETE CASCADE,
    CONSTRAINT fk_interes_local FOREIGN KEY (restaurante_id) REFERENCES restaurantes(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Día del mes elegido originalmente, para no perder el 29, 30 o 31 después de un mes corto.
ALTER TABLE informes_programados ADD COLUMN dia_ancla TINYINT UNSIGNED NULL,
    ADD CONSTRAINT ck_dia_ancla CHECK (dia_ancla BETWEEN 1 AND 31);
-- Un corte pendiente en el último día pudo venir de uno posterior: se recupera del último informe.
UPDATE informes_programados s SET s.dia_ancla=IF(s.siguiente=LAST_DAY(s.siguiente),
    GREATEST(DAY(s.siguiente),COALESCE((SELECT DAY(MAX(g.hasta)+INTERVAL 1 DAY)
        FROM informes_generados g WHERE g.restaurante_id=s.restaurante_id),0)),DAY(s.siguiente))
    WHERE s.frecuencia='mensual';

ALTER TABLE reportes_contenido ADD INDEX ix_reportes_contenido (tipo_contenido,contenido_id,estado,reporter_id);

ALTER TABLE notificaciones_empleado MODIFY tipo
    ENUM('nuevo_reporte','nuevo_restaurante','escalamiento','nueva_pqrs','publicacion_revision') NOT NULL;

-- Correo activo por defecto solo en cuentas nuevas. Cada persona puede apagarlo en Preferencias.
CREATE TRIGGER correo_inicial_cliente AFTER INSERT ON clientes FOR EACH ROW
    INSERT INTO preferencias_aviso(id,cliente_id,canal,tipo,habilitada)
    SELECT UUID(),NEW.id,'email',t.tipo,1 FROM (SELECT 'reserva' tipo UNION ALL SELECT 'pqrs'
        UNION ALL SELECT 'respuesta_resena' UNION ALL SELECT 'moderacion' UNION ALL SELECT 'equipo') t;
CREATE TRIGGER correo_inicial_empleado AFTER INSERT ON empleados FOR EACH ROW
    INSERT INTO preferencias_aviso(id,empleado_id,canal,tipo,habilitada)
    VALUES(UUID(),NEW.id,'email','publicacion_revision',1);
-- El tipo es nuevo: ningún empleado pudo haberlo desactivado antes.
INSERT INTO preferencias_aviso(id,empleado_id,canal,tipo,habilitada)
    SELECT UUID(),id,'email','publicacion_revision',1 FROM empleados;
