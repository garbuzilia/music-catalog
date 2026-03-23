"""GRB Music Catalog — каталог музыкальных альбомов на Flask + PostgreSQL."""

from flask import Flask, render_template, request, redirect, url_for, abort, session, jsonify
from flask import send_from_directory
from werkzeug.security import generate_password_hash, check_password_hash
from functools import wraps
from db import query, execute
import os

app = Flask(__name__)
app.secret_key = "music_catalog_secret_key_2024"

PER_PAGE = 8
CONTOUR  = os.environ.get("CONTOUR", "prod")


@app.context_processor
def inject_contour():
    """Передаёт CONTOUR во все шаблоны — для бейджика окружения в футере."""
    return {"contour": CONTOUR}

@app.route("/docs/")
@app.route("/docs/<path:filename>")
def docs(filename="index.html"):
    """Отдаёт сгенерированную документацию из папки docs/."""
    docs_dir = os.path.join(os.path.dirname(__file__), "docs")
    return send_from_directory(docs_dir, filename)


def current_user():
    """Возвращает текущего пользователя из сессии или None."""
    if "user_id" not in session:
        return None
    return query("SELECT id, username, role FROM users WHERE id = %s",
                 (session["user_id"],), fetchall=False)


def admin_required(f):
    """Декоратор: доступ только для роли admin, иначе 403."""
    @wraps(f)
    def decorated(*args, **kwargs):
        user = current_user()
        if not user or user["role"] != "admin":
            abort(403)
        return f(*args, **kwargs)
    return decorated


def get_favorite_ids(user):
    """Возвращает множество album_id из избранного пользователя."""
    if not user:
        return set()
    rows = query("SELECT album_id FROM favorites WHERE user_id = %s", (user["id"],))
    return set(r["album_id"] for r in rows)


@app.route("/")
def index():
    """Главная страница — каталог с фильтрами по жанру/исполнителю и пагинацией."""
    user = current_user()
    page      = request.args.get("page",      1,    type=int)
    genre_id  = request.args.get("genre_id",  None, type=int)
    artist_id = request.args.get("artist_id", None, type=int)

    offset = (page - 1) * PER_PAGE
    where_clauses, params = [], []

    if genre_id:
        where_clauses.append(
            "EXISTS (SELECT 1 FROM album_genres ag WHERE ag.album_id = a.id AND ag.genre_id = %s)"
        )
        params.append(genre_id)
    if artist_id:
        where_clauses.append("a.artist_id = %s")
        params.append(artist_id)

    where_sql = ("WHERE " + " AND ".join(where_clauses)) if where_clauses else ""

    total = query(f"SELECT COUNT(*) AS cnt FROM albums a {where_sql}",
                  params or None, fetchall=False)["cnt"]
    total_pages = max(1, (total + PER_PAGE - 1) // PER_PAGE)

    albums = query(f"""
        SELECT a.id, a.title, a.release_year, a.rating,
               a.cover_url, a.download_url, ar.name AS artist_name
        FROM   albums a
        JOIN   artists ar ON ar.id = a.artist_id
        {where_sql}
        ORDER  BY a.rating DESC
        LIMIT  %s OFFSET %s
    """, params + [PER_PAGE, offset])

    fav_ids = get_favorite_ids(user)
    for alb in albums:
        genres = query("""SELECT g.name FROM genres g
               JOIN album_genres ag ON ag.genre_id = g.id
               WHERE ag.album_id = %s""", (alb["id"],))
        alb["genres"] = [g["name"] for g in genres]
        alb["is_favorite"] = alb["id"] in fav_ids

    all_genres  = query("SELECT id, name FROM genres  ORDER BY name")
    all_artists = query("SELECT id, name FROM artists ORDER BY name")

    return render_template("index.html",
        albums=albums, page=page, total_pages=total_pages,
        genre_id=genre_id, artist_id=artist_id,
        all_genres=all_genres, all_artists=all_artists,
        user=user)


@app.route("/album/<int:album_id>")
def album_detail(album_id):
    """Детальная страница альбома."""
    user = current_user()
    album = query("""SELECT a.*, ar.name AS artist_name
           FROM albums a JOIN artists ar ON ar.id = a.artist_id
           WHERE a.id = %s""", (album_id,), fetchall=False)
    if not album:
        abort(404)
    genres = query("""SELECT g.name FROM genres g
           JOIN album_genres ag ON ag.genre_id = g.id
           WHERE ag.album_id = %s""", (album_id,))
    album["genres"] = [g["name"] for g in genres]
    fav_ids = get_favorite_ids(user)
    album["is_favorite"] = album_id in fav_ids
    return render_template("album.html", album=album, user=user)


@app.route("/search")
def search():
    """Поиск альбомов по названию через ILIKE. Ошибки БД передаются в шаблон."""
    user = current_user()
    q = request.args.get("q", "")
    try:
        albums = query("""
            SELECT a.id, a.title, a.release_year, a.rating,
                   a.cover_url, a.download_url, ar.name AS artist_name
            FROM   albums a
            JOIN   artists ar ON ar.id = a.artist_id
            WHERE  a.title ILIKE %s
            ORDER  BY a.rating DESC
        """, (f"%{q}%",))
    except Exception as e:
        return render_template("search.html", albums=[], query=q, error=str(e), user=user)

    fav_ids = get_favorite_ids(user)
    for alb in albums:
        try:
            genres = query("""SELECT g.name FROM genres g
                   JOIN album_genres ag ON ag.genre_id = g.id
                   WHERE ag.album_id = %s""", (alb["id"],))
            alb["genres"] = [g["name"] for g in genres]
        except:
            alb["genres"] = []
        alb["is_favorite"] = alb["id"] in fav_ids

    return render_template("search.html", albums=albums, query=q, error=None, user=user)


@app.route("/favorites")
def favorites():
    """Список избранных альбомов авторизованного пользователя."""
    user = current_user()
    if not user:
        return redirect(url_for("login"))

    albums = query("""
        SELECT a.id, a.title, a.release_year, a.rating,
               a.cover_url, a.download_url, ar.name AS artist_name
        FROM   albums a
        JOIN   artists ar ON ar.id = a.artist_id
        JOIN   favorites f ON f.album_id = a.id
        WHERE  f.user_id = %s
        ORDER  BY a.rating DESC
    """, (user["id"],))

    for alb in albums:
        genres = query("""SELECT g.name FROM genres g
               JOIN album_genres ag ON ag.genre_id = g.id
               WHERE ag.album_id = %s""", (alb["id"],))
        alb["genres"] = [g["name"] for g in genres]
        alb["is_favorite"] = True

    return render_template("favorites.html", albums=albums, user=user)


@app.route("/favorites/toggle/<int:album_id>", methods=["POST"])
def favorites_toggle(album_id):
    """AJAX: добавить/убрать альбом из избранного. Возвращает JSON."""
    user = current_user()
    if not user:
        return jsonify({"error": "not logged in"}), 401

    existing = query("SELECT 1 FROM favorites WHERE user_id=%s AND album_id=%s",
                     (user["id"], album_id), fetchall=False)
    if existing:
        execute("DELETE FROM favorites WHERE user_id=%s AND album_id=%s",
                (user["id"], album_id))
        return jsonify({"status": "removed"})
    else:
        execute("INSERT INTO favorites (user_id, album_id) VALUES (%s, %s)",
                (user["id"], album_id))
        return jsonify({"status": "added"})


@app.route("/login", methods=["GET", "POST"])
def login():
    """Страница входа. POST проверяет логин/пароль и создаёт сессию."""
    if current_user():
        return redirect(url_for("index"))
    error = None
    if request.method == "POST":
        username = request.form["username"].strip()
        password = request.form["password"]
        user = query("SELECT * FROM users WHERE username = %s", (username,), fetchall=False)
        if user and check_password_hash(user["password"], password):
            session["user_id"] = user["id"]
            return redirect(url_for("index"))
        else:
            error = "Неверный логин или пароль"
    return render_template("login.html", error=error, mode="login")


@app.route("/register", methods=["GET", "POST"])
def register():
    """Страница регистрации. Пароль хранится как bcrypt-хеш."""
    if current_user():
        return redirect(url_for("index"))
    error = None
    if request.method == "POST":
        username = request.form["username"].strip()
        password = request.form["password"]
        confirm  = request.form["confirm"]
        if not username or not password:
            error = "Заполните все поля"
        elif password != confirm:
            error = "Пароли не совпадают"
        elif len(password) < 4:
            error = "Пароль должен быть не менее 4 символов"
        else:
            existing = query("SELECT id FROM users WHERE username = %s", (username,), fetchall=False)
            if existing:
                error = "Пользователь с таким логином уже существует"
            else:
                hashed = generate_password_hash(password)
                execute("INSERT INTO users (username, password, role) VALUES (%s, %s, 'user')",
                        (username, hashed))
                user = query("SELECT id FROM users WHERE username = %s", (username,), fetchall=False)
                session["user_id"] = user["id"]
                return redirect(url_for("index"))
    return render_template("login.html", error=error, mode="register")


@app.route("/logout")
def logout():
    """Завершение сессии."""
    session.clear()
    return redirect(url_for("index"))


@app.route("/admin")
@admin_required
def admin():
    """Административная панель — список альбомов с редактированием и удалением."""
    albums = query("""
        SELECT a.id, a.title, a.release_year, a.rating,
               a.cover_url, a.download_url, a.description,
               ar.name AS artist_name
        FROM albums a JOIN artists ar ON ar.id = a.artist_id
        ORDER BY a.id
    """)
    for alb in albums:
        genre_rows = query("SELECT genre_id FROM album_genres WHERE album_id = %s", (alb["id"],))
        alb["genre_ids"] = [r["genre_id"] for r in genre_rows]
    artists = query("SELECT id, name FROM artists ORDER BY name")
    genres  = query("SELECT id, name FROM genres  ORDER BY name")
    return render_template("admin.html", albums=albums, artists=artists, genres=genres,
                           user=current_user())


def get_or_create_artist(name):
    """Возвращает id исполнителя или создаёт нового (поиск регистронезависимый)."""
    name = name.strip()
    artist = query("SELECT id FROM artists WHERE LOWER(name) = LOWER(%s)", (name,), fetchall=False)
    if artist:
        return artist["id"]
    execute("INSERT INTO artists (name) VALUES (%s)", (name,))
    return query("SELECT id FROM artists WHERE LOWER(name) = LOWER(%s)", (name,), fetchall=False)["id"]


@app.route("/admin/album/add", methods=["POST"])
@admin_required
def admin_add_album():
    """Добавление нового альбома. Исполнитель создаётся автоматически если не существует."""
    f = request.form
    artist_id = get_or_create_artist(f["artist_name"])
    execute("""INSERT INTO albums (title, artist_id, release_year, rating, cover_url, download_url, description)
           VALUES (%s, %s, %s, %s, %s, %s, %s)""",
        (f["title"], artist_id, f["release_year"], f["rating"],
         f["cover_url"], f["download_url"], f.get("description", "")))
    album = query("SELECT id FROM albums WHERE title=%s ORDER BY id DESC LIMIT 1",
                  (f["title"],), fetchall=False)
    if album and f.getlist("genre_ids"):
        for gid in f.getlist("genre_ids"):
            execute("INSERT INTO album_genres (album_id, genre_id) VALUES (%s, %s)", (album["id"], gid))
    return redirect(url_for("admin"))


@app.route("/admin/album/edit/<int:album_id>", methods=["POST"])
@admin_required
def admin_edit_album(album_id):
    """Редактирование альбома: обновляет все поля и пересохраняет жанры."""
    f = request.form
    artist_id = get_or_create_artist(f["artist_name"])
    execute("""UPDATE albums SET title=%s, artist_id=%s, release_year=%s, rating=%s,
               cover_url=%s, download_url=%s, description=%s WHERE id=%s""",
        (f["title"], artist_id, f["release_year"], f["rating"],
         f["cover_url"], f["download_url"], f.get("description", ""), album_id))
    execute("DELETE FROM album_genres WHERE album_id=%s", (album_id,))
    for gid in f.getlist("genre_ids"):
        execute("INSERT INTO album_genres (album_id, genre_id) VALUES (%s, %s)", (album_id, gid))
    return redirect(url_for("admin"))


@app.route("/admin/album/delete/<int:album_id>", methods=["POST"])
@admin_required
def admin_delete_album(album_id):
    """Удаление альбома."""
    execute("DELETE FROM albums WHERE id=%s", (album_id,))
    return redirect(url_for("admin"))


@app.route("/admin/migrations")
@admin_required
def admin_migrations():
    """Страница миграций — история Flyway и структура таблицы albums."""
    history = query("""
        SELECT version, description, type, installed_on, success
        FROM flyway_schema_history
        ORDER BY installed_rank
    """)
    columns = query("""
        SELECT column_name, data_type
        FROM information_schema.columns
        WHERE table_name = 'albums'
        ORDER BY ordinal_position
    """)
    return render_template("migrations.html",
                           history=history, columns=columns,
                           contour=CONTOUR,
                           db_name=os.environ.get("DB_NAME", "?"),
                           user=current_user())


if __name__ == "__main__":
    port = int(os.environ.get("PORT", "5000"))
    app.run(debug=True, host='0.0.0.0', port=port)
