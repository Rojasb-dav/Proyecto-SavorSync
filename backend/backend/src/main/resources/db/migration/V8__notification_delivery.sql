-- DEMO-06: datos de entrega opcionales. No se infieren recursos para avisos históricos.
CREATE TABLE preferencias_aviso (
 id CHAR(36) PRIMARY KEY, cliente_id CHAR(36), empleado_id CHAR(36),
 canal ENUM('in_app','email','push') NOT NULL, tipo VARCHAR(32) NOT NULL,
 habilitada BOOLEAN NOT NULL, silencio_hasta DATETIME(6),
 CHECK ((cliente_id IS NULL) <> (empleado_id IS NULL)),
 CHECK (empleado_id IS NULL OR canal <> 'push'),
 FOREIGN KEY (cliente_id) REFERENCES clientes(id),
 FOREIGN KEY (empleado_id) REFERENCES empleados(id),
 UNIQUE(cliente_id, canal, tipo), UNIQUE(empleado_id, canal, tipo)
);

CREATE TABLE dispositivos_push (
 id CHAR(36) PRIMARY KEY, cliente_id CHAR(36) NOT NULL, sesion_id CHAR(36) NOT NULL,
 instalacion CHAR(36) NOT NULL UNIQUE, plataforma ENUM('android') NOT NULL,
 cifrado VARBINARY(4200), version_clave SMALLINT NOT NULL, huella BINARY(32) UNIQUE,
 alta DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
 renovado DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6), baja DATETIME(6),
 CHECK ((baja IS NULL AND cifrado IS NOT NULL AND huella IS NOT NULL)
     OR (baja IS NOT NULL AND cifrado IS NULL AND huella IS NULL)),
 FOREIGN KEY(cliente_id) REFERENCES clientes(id),
 FOREIGN KEY(sesion_id) REFERENCES sesiones_cliente(id),
 INDEX ix_dispositivo_cliente(cliente_id,baja)
);

CREATE TRIGGER desactivar_push AFTER UPDATE ON sesiones_cliente FOR EACH ROW
 UPDATE dispositivos_push SET baja=NOW(6),cifrado=NULL,huella=NULL
 WHERE sesion_id=NEW.id AND baja IS NULL AND (NOT (NEW.activa <=> 1)
   OR NEW.expires_at<=NOW() OR NOT (NEW.session_token <=> OLD.session_token));

ALTER TABLE notificaciones_cliente
 ADD evento CHAR(36), ADD recurso VARCHAR(32), ADD recurso_id CHAR(36),
 ADD archivada BOOLEAN NOT NULL DEFAULT FALSE,
 ADD CONSTRAINT ck_recurso_cliente CHECK ((recurso IS NULL) = (recurso_id IS NULL)),
 ADD UNIQUE (cliente_id,evento),
 ADD INDEX ix_bandeja_cliente (cliente_id,archivada,leida,created_at);
ALTER TABLE notificaciones_empleado
 ADD evento CHAR(36), ADD recurso VARCHAR(32), ADD recurso_id CHAR(36),
 ADD archivada BOOLEAN NOT NULL DEFAULT FALSE,
 ADD CONSTRAINT ck_recurso_empleado CHECK ((recurso IS NULL) = (recurso_id IS NULL)),
 ADD UNIQUE (empleado_id,evento),
 ADD INDEX ix_bandeja_empleado (empleado_id,archivada,leida,created_at);

CREATE TABLE entregas_aviso (
 id BIGINT AUTO_INCREMENT PRIMARY KEY, aviso_cliente CHAR(36), aviso_empleado CHAR(36),
 canal ENUM('email','push') NOT NULL, dispositivo CHAR(36),
 clave BINARY(32) NOT NULL UNIQUE, estado ENUM('pendiente','aceptada','cancelada','incierta','agotada') NOT NULL DEFAULT 'pendiente',
 intentos TINYINT UNSIGNED NOT NULL DEFAULT 0, siguiente DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
 creado DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6), motivo VARCHAR(24),
 CHECK ((aviso_cliente IS NULL) <> (aviso_empleado IS NULL)),
 CHECK ((canal='push')=(dispositivo IS NOT NULL)),
 FOREIGN KEY(aviso_cliente) REFERENCES notificaciones_cliente(id),
 FOREIGN KEY(aviso_empleado) REFERENCES notificaciones_empleado(id),
 FOREIGN KEY(dispositivo) REFERENCES dispositivos_push(id),
 INDEX ix_pendientes(estado,siguiente), INDEX ix_limpieza(creado)
);

CREATE TRIGGER preparar_aviso_cliente BEFORE INSERT ON notificaciones_cliente FOR EACH ROW
 FOLLOWS before_insert_notificaciones_cliente
 SET NEW.evento=COALESCE(NEW.evento,NEW.id),
 NEW.archivada=EXISTS(SELECT 1 FROM preferencias_aviso p WHERE p.cliente_id=NEW.cliente_id
 AND p.canal='in_app' AND p.tipo=NEW.tipo AND (p.habilitada=0 OR p.silencio_hasta>NOW()));

CREATE TRIGGER encolar_aviso_cliente AFTER INSERT ON notificaciones_cliente FOR EACH ROW
 INSERT INTO entregas_aviso(aviso_cliente,canal,dispositivo,clave)
 SELECT NEW.id,p.canal,d.id,UNHEX(SHA2(CONCAT('cliente:',NEW.cliente_id,':',NEW.evento,':',p.canal,':',COALESCE(d.id,'')),256))
 FROM preferencias_aviso p
 LEFT JOIN dispositivos_push d ON p.canal='push' AND d.cliente_id=NEW.cliente_id AND d.baja IS NULL
 WHERE p.cliente_id=NEW.cliente_id AND p.tipo=NEW.tipo AND p.habilitada=1
 AND (p.silencio_hasta IS NULL OR p.silencio_hasta<=NOW())
 AND (p.canal='email' OR d.id IS NOT NULL);

CREATE TRIGGER preparar_aviso_empleado BEFORE INSERT ON notificaciones_empleado FOR EACH ROW
 FOLLOWS before_insert_notificaciones_empleado
 SET NEW.evento=COALESCE(NEW.evento,NEW.id),
 NEW.archivada=EXISTS(SELECT 1 FROM preferencias_aviso p WHERE p.empleado_id=NEW.empleado_id
 AND p.canal='in_app' AND p.tipo=NEW.tipo AND (p.habilitada=0 OR p.silencio_hasta>NOW()));

CREATE TRIGGER encolar_aviso_empleado AFTER INSERT ON notificaciones_empleado FOR EACH ROW
 INSERT INTO entregas_aviso(aviso_empleado,canal,dispositivo,clave)
 SELECT NEW.id,p.canal,NULL,UNHEX(SHA2(CONCAT('empleado:',NEW.empleado_id,':',NEW.evento,':',p.canal),256))
 FROM preferencias_aviso p

 WHERE p.empleado_id=NEW.empleado_id AND p.tipo=NEW.tipo AND p.habilitada=1
 AND (p.silencio_hasta IS NULL OR p.silencio_hasta<=NOW())
 AND (p.canal='email');
