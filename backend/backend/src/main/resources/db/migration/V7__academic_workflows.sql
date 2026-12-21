-- V1 inherits database collation. Use the same database default for FK columns.
ALTER TABLE clientes ADD COLUMN private_account BOOLEAN NOT NULL DEFAULT FALSE;
CREATE TABLE solicitudes_seguimiento (
  solicitante CHAR(36) NOT NULL, destino CHAR(36) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (solicitante,destino),
  FOREIGN KEY (solicitante) REFERENCES clientes(id),
  FOREIGN KEY (destino) REFERENCES clientes(id),
  CHECK (solicitante <> destino)
);
ALTER TABLE publicaciones ADD COLUMN purged_at TIMESTAMP NULL,
  ADD INDEX ix_retencion(purged_at,deleted_at);
CREATE TABLE revisiones_publicacion (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  publicacion_id CHAR(36) NOT NULL,
  contenido TEXT NOT NULL, calificacion TINYINT, fotos JSON NOT NULL,
  fecha TIMESTAMP(6) DEFAULT CURRENT_TIMESTAMP(6),
  FOREIGN KEY (publicacion_id) REFERENCES publicaciones(id)
);
CREATE TABLE historial_menu (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  restaurante_id CHAR(36) NOT NULL, plato_id CHAR(36) NOT NULL,
  operacion VARCHAR(10) NOT NULL, nombre VARCHAR(100) NOT NULL,
  categoria VARCHAR(50), descripcion TEXT, precio DECIMAL(10,2), disponible BOOLEAN,
  fecha TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (restaurante_id) REFERENCES restaurantes(id)
);
CREATE TRIGGER menu_audit_insert AFTER INSERT ON menu_restaurante FOR EACH ROW
  INSERT INTO historial_menu(restaurante_id,plato_id,operacion,nombre,categoria,descripcion,precio,disponible)
  VALUES(NEW.restaurante_id,NEW.id,'alta',NEW.nombre,NEW.categoria,NEW.descripcion,NEW.precio,NEW.disponible);
CREATE TRIGGER menu_audit_update AFTER UPDATE ON menu_restaurante FOR EACH ROW
  INSERT INTO historial_menu(restaurante_id,plato_id,operacion,nombre,categoria,descripcion,precio,disponible)
  VALUES(NEW.restaurante_id,NEW.id,'cambio',NEW.nombre,NEW.categoria,NEW.descripcion,NEW.precio,NEW.disponible);
CREATE TRIGGER menu_audit_delete AFTER DELETE ON menu_restaurante FOR EACH ROW
  INSERT INTO historial_menu(restaurante_id,plato_id,operacion,nombre,categoria,descripcion,precio,disponible)
  VALUES(OLD.restaurante_id,OLD.id,'baja',OLD.nombre,OLD.categoria,OLD.descripcion,OLD.precio,OLD.disponible);
CREATE TABLE horarios_especiales (
  restaurante_id CHAR(36) NOT NULL, fecha DATE NOT NULL,
  hora_apertura TIME, hora_cierre TIME, cerrado BOOLEAN NOT NULL,
  PRIMARY KEY(restaurante_id,fecha),
  FOREIGN KEY (restaurante_id) REFERENCES restaurantes(id)
);
ALTER TABLE menu_restaurante ADD COLUMN image_url VARCHAR(500);
ALTER TABLE restaurantes ADD COLUMN image_url VARCHAR(500);
ALTER TABLE promociones_restaurante ADD COLUMN evento BOOLEAN NOT NULL DEFAULT FALSE;
CREATE TABLE respuestas_resena (
  publicacion_id CHAR(36) PRIMARY KEY, respuesta VARCHAR(500) NOT NULL,
  fecha TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (publicacion_id) REFERENCES publicaciones(id)
);
CREATE TABLE historial_pqrs (
  id BIGINT AUTO_INCREMENT PRIMARY KEY, pqrs_id CHAR(36) NOT NULL,
  estado VARCHAR(20) NOT NULL, respuesta TEXT, empleado_id CHAR(36),
  fecha TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (pqrs_id) REFERENCES pqrs(id),
  FOREIGN KEY (empleado_id) REFERENCES empleados(id)
);
INSERT INTO historial_pqrs(pqrs_id,estado,respuesta,empleado_id,fecha)
SELECT id,estado,respuesta,empleado_id,COALESCE(updated_at,created_at,CURRENT_TIMESTAMP) FROM pqrs;
CREATE TRIGGER pqrs_registro AFTER INSERT ON pqrs FOR EACH ROW
  INSERT INTO historial_pqrs(pqrs_id,estado,respuesta,empleado_id)
  VALUES(NEW.id,NEW.estado,NEW.respuesta,NEW.empleado_id);
CREATE TRIGGER pqrs_cambio AFTER UPDATE ON pqrs FOR EACH ROW
  INSERT INTO historial_pqrs(pqrs_id,estado,respuesta,empleado_id)
  VALUES(NEW.id,NEW.estado,NEW.respuesta,NEW.empleado_id);
CREATE TABLE informes_programados (
  restaurante_id CHAR(36) PRIMARY KEY, frecuencia ENUM('semanal','mensual') NOT NULL,
  siguiente DATE NOT NULL, FOREIGN KEY (restaurante_id) REFERENCES restaurantes(id)
);
CREATE TABLE informes_generados (
  restaurante_id CHAR(36) NOT NULL, desde DATE NOT NULL, hasta DATE NOT NULL,
  contenido MEDIUMBLOB NOT NULL, PRIMARY KEY(restaurante_id,desde,hasta),
  FOREIGN KEY (restaurante_id) REFERENCES restaurantes(id)
);
