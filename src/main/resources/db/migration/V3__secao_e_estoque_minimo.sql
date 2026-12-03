ALTER TABLE material
    ADD COLUMN secao VARCHAR(80) NOT NULL DEFAULT '',
    ADD COLUMN quantidade_minima INTEGER NOT NULL DEFAULT 0 CHECK (quantidade_minima >= 0);
