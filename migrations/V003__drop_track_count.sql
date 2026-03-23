ALTER TABLE albums DROP COLUMN IF EXISTS track_count;

DO $$ BEGIN
    RAISE NOTICE 'V003 applied: track_count удалён, контур=%, база=%', '${CONTOUR}', '${DB_NAME}';
END $$;
