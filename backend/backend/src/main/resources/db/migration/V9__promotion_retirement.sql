-- Solo para copias sintéticas autorizadas. UTC, sin inferir bajas desde updated_at.
ALTER TABLE promociones_restaurante
    ADD COLUMN desactivada_at DATETIME(6) NULL,
    ADD COLUMN retirada_at DATETIME(6) NULL,
    ADD INDEX ix_promociones_retiro (activa, retirada_at, desactivada_at);
