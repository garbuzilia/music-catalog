#!/bin/bash
set -e

if ! command -v flyway &>/dev/null; then
    echo "ОШИБКА: flyway не найден на runner"
    exit 1
fi

BRANCH="${BRANCH:-${CI_COMMIT_BRANCH:-$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo 'dev')}}"

case "$BRANCH" in
    main|master) CONTOUR="prod"; DB_NAME="${DB_NAME_PROD:-music_catalog_prod}" ;;
    dev)         CONTOUR="dev";  DB_NAME="${DB_NAME_DEV:-music_catalog_dev}"   ;;
    test)        CONTOUR="test"; DB_NAME="${DB_NAME_TEST:-music_catalog_test}" ;;
    *)           CONTOUR="dev";  DB_NAME="${DB_NAME_DEV:-music_catalog_dev}"   ;;
esac

DB_USER="${DB_USER:-music_user}"
DB_PASS="${DB_PASS:-music_pass}"
DB_HOST="${DB_HOST:-localhost}"
DB_PORT="${DB_PORT:-5432}"

case "$CONTOUR" in
    prod) PER_PAGE=8 ;;
    dev)  PER_PAGE=4 ;;
    test) PER_PAGE=2 ;;
esac

echo "Контур: $CONTOUR | База: $DB_NAME"

ADMIN_HASH=$(python3 -c \
    "from werkzeug.security import generate_password_hash; print(generate_password_hash('admin'))")
TEST_HASH=$(python3 -c \
    "from werkzeug.security import generate_password_hash; print(generate_password_hash('test1234'))")

export PGPASSWORD="$DB_PASS"
DB_EXISTS=$(psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d postgres -t -c \
    "SELECT COUNT(*) FROM pg_database WHERE datname='$DB_NAME';" | tr -d ' ')

if [ "$DB_EXISTS" = "0" ]; then
    psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d postgres -c \
        "CREATE DATABASE \"$DB_NAME\" OWNER \"$DB_USER\";"
fi

FLYWAY_ARGS=(
    -configFiles="$(dirname "$0")/flyway.conf"
    -url="jdbc:postgresql://${DB_HOST}:${DB_PORT}/${DB_NAME}"
    -user="$DB_USER"
    -password="$DB_PASS"
    "-placeholders.CONTOUR=$CONTOUR"
    "-placeholders.DB_NAME=$DB_NAME"
    "-placeholders.ADMIN_PASS=$ADMIN_HASH"
    "-placeholders.TEST_PASS=$TEST_HASH"
    "-placeholders.PER_PAGE=$PER_PAGE"
)

flyway "${FLYWAY_ARGS[@]}" repair
flyway "${FLYWAY_ARGS[@]}" migrate
flyway "${FLYWAY_ARGS[@]}" info
