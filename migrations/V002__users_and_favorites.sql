CREATE TABLE IF NOT EXISTS users (
    id       SERIAL PRIMARY KEY,
    username VARCHAR(100) NOT NULL UNIQUE,
    password TEXT         NOT NULL,
    role     VARCHAR(20)  NOT NULL DEFAULT 'user'
);

CREATE TABLE IF NOT EXISTS favorites (
    user_id  INTEGER REFERENCES users(id)  ON DELETE CASCADE,
    album_id INTEGER REFERENCES albums(id) ON DELETE CASCADE,
    PRIMARY KEY (user_id, album_id)
);

DO $$ BEGIN
    RAISE NOTICE 'V002 applied: контур=%, база=%', '${CONTOUR}', '${DB_NAME}';
END $$;
