CREATE TABLE IF NOT EXISTS artists (
    id      SERIAL PRIMARY KEY,
    name    VARCHAR(200) NOT NULL,
    country VARCHAR(100),
    formed  INTEGER
);

CREATE TABLE IF NOT EXISTS genres (
    id   SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS albums (
    id           SERIAL PRIMARY KEY,
    title        VARCHAR(200) NOT NULL,
    artist_id    INTEGER REFERENCES artists(id) ON DELETE CASCADE,
    release_year INTEGER,
    rating       NUMERIC(3,1) DEFAULT 0.0,
    cover_url    TEXT,
    download_url TEXT,
    description  TEXT
);

CREATE TABLE IF NOT EXISTS album_genres (
    album_id INTEGER REFERENCES albums(id)  ON DELETE CASCADE,
    genre_id INTEGER REFERENCES genres(id)  ON DELETE CASCADE,
    PRIMARY KEY (album_id, genre_id)
);

-- Уникальные индексы — нужны для ON CONFLICT в V005__seed_data.sql
CREATE UNIQUE INDEX IF NOT EXISTS albums_title_artist_uidx
    ON albums (title, artist_id);

CREATE UNIQUE INDEX IF NOT EXISTS artists_name_lower_uidx
    ON artists (LOWER(name));

DO $$ BEGIN
    RAISE NOTICE 'V001 applied: контур=%, база=%', '${CONTOUR}', '${DB_NAME}';
END $$;
