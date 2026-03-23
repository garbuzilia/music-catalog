-- ── Жанры ─────────────────────────────────────────────────────────────────────

INSERT INTO genres (name) VALUES
    ('Rock'), ('Progressive Rock'), ('Grunge'),
    ('Electronic'), ('Pop'), ('Metal'), ('Alternative')
ON CONFLICT (name) DO NOTHING;

-- ── Исполнители ───────────────────────────────────────────────────────────────

INSERT INTO artists (name, country, formed) VALUES
    ('Pink Floyd',  'UK',  1965),
    ('Nirvana',     'USA', 1987),
    ('Daft Punk',   'FR',  1993),
    ('The Beatles', 'UK',  1960),
    ('Radiohead',   'UK',  1985),
    ('Metallica',   'USA', 1981)
ON CONFLICT (LOWER(name)) DO UPDATE
    SET country = EXCLUDED.country,
        formed  = EXCLUDED.formed;

-- ── Альбомы (все контуры) ─────────────────────────────────────────────────────

INSERT INTO albums (title, artist_id, release_year, rating, cover_url, download_url, description)
SELECT 'The Dark Side of the Moon',
       (SELECT id FROM artists WHERE LOWER(name) = 'pink floyd'),
       1973, 9.8,
       'https://upload.wikimedia.org/wikipedia/en/3/3b/Dark_Side_of_the_Moon.png',
       '#', 'Концептуальный альбом о человеческом опыте, жадности, времени и психическом здоровье.'
ON CONFLICT (title, artist_id) DO UPDATE
    SET cover_url = EXCLUDED.cover_url, rating = EXCLUDED.rating,
        release_year = EXCLUDED.release_year, description = EXCLUDED.description;

INSERT INTO albums (title, artist_id, release_year, rating, cover_url, download_url, description)
SELECT 'Nevermind',
       (SELECT id FROM artists WHERE LOWER(name) = 'nirvana'),
       1991, 9.5,
       'https://upload.wikimedia.org/wikipedia/en/b/b7/NirvanaNevermindalbumcover.jpg',
       '#', 'Прорывной альбом гранжа, изменивший музыкальную индустрию.'
ON CONFLICT (title, artist_id) DO UPDATE
    SET cover_url = EXCLUDED.cover_url, rating = EXCLUDED.rating,
        release_year = EXCLUDED.release_year, description = EXCLUDED.description;

-- ── Альбомы (dev + prod) ──────────────────────────────────────────────────────

DO $$ BEGIN IF '${CONTOUR}' IN ('dev', 'prod') THEN

    INSERT INTO albums (title, artist_id, release_year, rating, cover_url, download_url, description)
    SELECT 'Abbey Road',
           (SELECT id FROM artists WHERE LOWER(name) = 'the beatles'),
           1969, 9.7,
           'https://upload.wikimedia.org/wikipedia/commons/thumb/a/a4/The_Beatles_Abbey_Road_album_cover.jpg/1280px-The_Beatles_Abbey_Road_album_cover.jpg',
           '#', 'Предпоследний студийный альбом The Beatles.'
    ON CONFLICT (title, artist_id) DO UPDATE
        SET cover_url = EXCLUDED.cover_url, rating = EXCLUDED.rating,
            release_year = EXCLUDED.release_year, description = EXCLUDED.description;

END IF; END $$;

-- ── Альбомы (только prod) ─────────────────────────────────────────────────────

DO $$ BEGIN IF '${CONTOUR}' = 'prod' THEN

    INSERT INTO albums (title, artist_id, release_year, rating, cover_url, download_url, description)
    SELECT 'Random Access Memories',
           (SELECT id FROM artists WHERE LOWER(name) = 'daft punk'),
           2013, 9.2,
           'https://upload.wikimedia.org/wikipedia/ru/2/26/Daft_Punk_-_Random_Access_Memories.png',
           '#', 'Дань уважения дискотечной эре.'
    ON CONFLICT (title, artist_id) DO UPDATE
        SET cover_url = EXCLUDED.cover_url, rating = EXCLUDED.rating,
            release_year = EXCLUDED.release_year, description = EXCLUDED.description;

    INSERT INTO albums (title, artist_id, release_year, rating, cover_url, download_url, description)
    SELECT 'OK Computer',
           (SELECT id FROM artists WHERE LOWER(name) = 'radiohead'),
           1997, 9.6,
           'https://upload.wikimedia.org/wikipedia/en/b/ba/Radioheadokcomputer.png',
           '#', 'Альбом об отчуждении и технологическом прогрессе.'
    ON CONFLICT (title, artist_id) DO UPDATE
        SET cover_url = EXCLUDED.cover_url, rating = EXCLUDED.rating,
            release_year = EXCLUDED.release_year, description = EXCLUDED.description;

    INSERT INTO albums (title, artist_id, release_year, rating, cover_url, download_url, description)
    SELECT 'Master of Puppets',
           (SELECT id FROM artists WHERE LOWER(name) = 'metallica'),
           1986, 9.4,
           'https://upload.wikimedia.org/wikipedia/en/b/b2/Metallica_-_Master_of_Puppets_cover.jpg',
           '#', 'Вершина трэш-метала.'
    ON CONFLICT (title, artist_id) DO UPDATE
        SET cover_url = EXCLUDED.cover_url, rating = EXCLUDED.rating,
            release_year = EXCLUDED.release_year, description = EXCLUDED.description;

    INSERT INTO albums (title, artist_id, release_year, rating, cover_url, download_url, description)
    SELECT 'Wish You Were Here',
           (SELECT id FROM artists WHERE LOWER(name) = 'pink floyd'),
           1975, 9.3,
           'https://upload.wikimedia.org/wikipedia/ru/3/39/WishYouWereHere-300.jpg',
           '#', 'Посвящение Сиду Барретту.'
    ON CONFLICT (title, artist_id) DO UPDATE
        SET cover_url = EXCLUDED.cover_url, rating = EXCLUDED.rating,
            release_year = EXCLUDED.release_year, description = EXCLUDED.description;

    INSERT INTO albums (title, artist_id, release_year, rating, cover_url, download_url, description)
    SELECT 'In Utero',
           (SELECT id FROM artists WHERE LOWER(name) = 'nirvana'),
           1993, 9.0,
           'https://upload.wikimedia.org/wikipedia/ru/b/bd/Inutero_cover.jpg',
           '#', 'Последний студийный альбом Nirvana.'
    ON CONFLICT (title, artist_id) DO UPDATE
        SET cover_url = EXCLUDED.cover_url, rating = EXCLUDED.rating,
            release_year = EXCLUDED.release_year, description = EXCLUDED.description;

END IF; END $$;

-- ── Жанры альбомов ────────────────────────────────────────────────────────────

INSERT INTO album_genres (album_id, genre_id)
SELECT a.id, g.id FROM albums a, genres g
WHERE a.title = 'The Dark Side of the Moon' AND g.name IN ('Rock', 'Progressive Rock')
ON CONFLICT DO NOTHING;

INSERT INTO album_genres (album_id, genre_id)
SELECT a.id, g.id FROM albums a, genres g
WHERE a.title = 'Nevermind' AND g.name IN ('Rock', 'Grunge')
ON CONFLICT DO NOTHING;

INSERT INTO album_genres (album_id, genre_id)
SELECT a.id, g.id FROM albums a, genres g
WHERE a.title = 'Abbey Road' AND g.name IN ('Rock', 'Pop')
ON CONFLICT DO NOTHING;

INSERT INTO album_genres (album_id, genre_id)
SELECT a.id, g.id FROM albums a, genres g
WHERE a.title = 'Random Access Memories' AND g.name IN ('Electronic', 'Pop')
ON CONFLICT DO NOTHING;

INSERT INTO album_genres (album_id, genre_id)
SELECT a.id, g.id FROM albums a, genres g
WHERE a.title = 'OK Computer' AND g.name IN ('Rock', 'Alternative')
ON CONFLICT DO NOTHING;

INSERT INTO album_genres (album_id, genre_id)
SELECT a.id, g.id FROM albums a, genres g
WHERE a.title = 'Master of Puppets' AND g.name IN ('Rock', 'Metal')
ON CONFLICT DO NOTHING;

INSERT INTO album_genres (album_id, genre_id)
SELECT a.id, g.id FROM albums a, genres g
WHERE a.title = 'Wish You Were Here' AND g.name IN ('Rock', 'Progressive Rock')
ON CONFLICT DO NOTHING;

INSERT INTO album_genres (album_id, genre_id)
SELECT a.id, g.id FROM albums a, genres g
WHERE a.title = 'In Utero' AND g.name IN ('Rock', 'Grunge')
ON CONFLICT DO NOTHING;

-- ── Пользователи ──────────────────────────────────────────────────────────────

INSERT INTO users (username, password, role)
VALUES ('admin_${CONTOUR}', '${ADMIN_PASS}', 'admin')
ON CONFLICT (username) DO UPDATE
    SET password = EXCLUDED.password, role = EXCLUDED.role;

INSERT INTO users (username, password, role)
VALUES ('testuser', '${TEST_PASS}', 'user')
ON CONFLICT (username) DO UPDATE
    SET password = EXCLUDED.password;

DO $$ BEGIN
    RAISE NOTICE 'seed applied: контур=%, per_page=${PER_PAGE}', '${CONTOUR}';
END $$;
