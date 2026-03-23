# GRB Music Catalog

Каталог музыкальных альбомов. Стек: Flask + PostgreSQL + Flyway + GitLab CI/CD.

---

## Структура

```
app.py                    # Flask-маршруты
db.py                     # Подключение к PostgreSQL (query / execute)
migrations/
  V001__initial_schema.sql
  V002__users_and_favorites.sql
  R__seed_data.sql        # Начальные данные, повторяемая миграция
tests/
  test_app.py             # Юнит-тесты
  test_ui.py              # UI-тесты (Selenium)
migrate.sh                # Запуск Flyway, выбирает БД по ветке
deploy.sh                 # Деплой: стоп → распаковка → старт сервиса
.gitlab-ci.yml            # CI/CD пайплайн
sonar-project.properties  # Конфиг SonarQube
music_catalog.service     # systemd unit (кладётся на сервер вручную)
```

---

## Лабораторная 3 — CRUD, связи, SQL 

**Схема БД:**
- Один ко многим: `artists → albums`, `albums → album_genres`, `users → favorites`
- Многие ко многим: `albums ↔ genres` через `album_genres`, `users ↔ albums` через `favorites`

**SQL без ORM.** `db.py` содержит две обёртки над psycopg2: `query()` для SELECT, `execute()` для INSERT/UPDATE/DELETE. Все пользовательские данные передаются через `%s`-плейсхолдеры — стандартная защита от SQL-инъекций в psycopg2.

**Комбобоксы** на главной — фильтры по жанру и исполнителю. При изменении значения форма отправляется автоматически (`onchange="this.form.submit()"`). Flask динамически добавляет WHERE-условия в запрос.

**Пагинация** — `LIMIT %s OFFSET %s`, номер страницы из query-параметра `?page=`.

---

## Лабораторная 4 — CI/CD пайплайн

```
build → test → sonar → migrate → deploy → ui_test → docs
```

**build** — упаковывает проект в `music_catalog.tar.gz`, исключая `.git`, `__pycache__`, виртуальные окружения. Архив передаётся следующим стадиям через `artifacts`.

**test** — `pytest` с флагами `--cov` и `--junitxml`. Генерирует `coverage.xml` и `report.xml` для SonarQube.

**deploy** — запускает `deploy.sh`: останавливает systemd-сервис, распаковывает архив в `/opt/music_catalog`, перезапускает сервис. При падении старта — откат к резервной копии. Выполняется только из `main`/`master`.

При пуше с поломанным тестом: стадия `test` падает → `deploy` не запускается → приложение на сервере не меняется.

---

## Лабораторная 5 — UI-тесты и документация

**UI-тесты** (`tests/test_ui.py`) запускаются Selenium в headless Chrome после деплоя. Два теста: загрузка главной страницы и успешный вход. Управляются переменными окружения `APP_URL`, `TEST_USER`, `TEST_PASS`.

**Документация** генерируется через `pdoc`:
```bash
python3 -m pdoc app db --output-dir public --docformat google
```
Читает docstring'и из `app.py` и `db.py`, собирает HTML в папку `public/`, копирует на сервер в `/opt/music_catalog/docs/`. Доступна по маршруту `/docs/`. Стадия `docs` в пайплайне запускается вручную или при установке тега.

---

## Лабораторная 6 — Миграции (Flyway)

Flyway ведёт таблицу `flyway_schema_history` с контрольными суммами применённых файлов. При каждом запуске применяет только новые файлы.

**Типы файлов:**
- `V001__...`, `V002__...` — версионные, выполняются один раз, содержат `CREATE TABLE`
- `R__seed_data.sql` — повторяемая, выполняется заново при изменении файла, содержит `INSERT ... ON CONFLICT DO UPDATE`

**Три контура.** `migrate.sh` определяет контур по ветке и передаёт имя БД в Flyway:

| Ветка | Контур | База данных |
|-------|--------|-------------|
| `main` / `master` | prod | `music_catalog_prod` |
| `dev` | dev | `music_catalog_dev` |
| `test` | test | `music_catalog_test` |

Контур передаётся в SQL как плейсхолдер `${CONTOUR}`. В `R__seed_data.sql` блоки `DO $$ BEGIN IF '${CONTOUR}' = 'prod' THEN ... END IF; END $$` управляют количеством загружаемых данных: prod — 8 альбомов, dev — 3, test — 2.

Добавление новой колонки: создать `V003__....sql` с `ALTER TABLE` → запушить в нужную ветку → Flyway применит файл только для соответствующей БД.

---

## Лабораторная 7 — SonarQube

SonarQube анализирует код статически и формирует отчёт по разделам:

- **Bugs** — логические ошибки, которые могут привести к неправильной работе
- **Vulnerabilities** — уязвимости безопасности (инъекции, небезопасное хранение данных и т.д.)
- **Code Smells** — дублирование, слишком длинные функции, неиспользуемые переменные
- **Security Hotspots** — места, требующие ручной проверки (например, захардкоженный `secret_key`)
- **Coverage** — процент строк, покрытых тестами (из `coverage.xml`)

Стадия `sonar` в пайплайне запускает `sonar-scanner`, который читает настройки из `sonar-project.properties` и отправляет результаты на сервер. Адрес сервера и токен хранятся в GitLab CI/CD Variables (`SONAR_HOST_URL`, `SONAR_TOKEN`). Стадия помечена `allow_failure: true` — недоступность SonarQube не блокирует деплой.

---

## Переменные окружения

| Переменная | Назначение | Дефолт |
|------------|------------|--------|
| `DB_NAME` | Имя базы данных | `music_catalog_dev` |
| `DB_USER` | Пользователь PostgreSQL | `music_user` |
| `DB_PASS` | Пароль | `music_pass` |
| `DB_HOST` | Хост | `localhost` |
| `DB_PORT` | Порт | `5432` |
| `APP_URL` | URL для UI-тестов | `http://localhost:5000` |
| `TEST_USER` | Логин для UI-тестов | `testuser` |
| `TEST_PASS` | Пароль для UI-тестов | `test1234` |
