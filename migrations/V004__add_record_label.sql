ALTER TABLE albums ADD COLUMN IF NOT EXISTS record_label VARCHAR(200);

DO $$ BEGIN
    RAISE NOTICE 'V003 applied: record_label добавлен, контур=%, база=%', '${CONTOUR}', '${DB_NAME}';
END $$;
