#!/bin/bash
# setup_databases.sh — подготовка PostgreSQL для трёх контуров
# Запускать ОДИН РАЗ на сервере от имени пользователя с правами sudo.
#
# Создаёт:
#   - пользователя music_user
#   - три базы: music_catalog_prod, music_catalog_dev, music_catalog_test

set -e

DB_USER="music_user"
DB_PASS="music_pass"

echo "=== Настройка PostgreSQL для GRB Music Catalog ==="

# Создаём пользователя (если нет)
sudo -u postgres psql -tc \
    "SELECT 1 FROM pg_roles WHERE rolname='$DB_USER'" | grep -q 1 || \
sudo -u postgres psql -c \
    "CREATE USER $DB_USER WITH PASSWORD '$DB_PASS';"

echo "[1] Пользователь $DB_USER готов"

# Создаём три базы данных
for DB in music_catalog_prod music_catalog_dev music_catalog_test; do
    EXISTS=$(sudo -u postgres psql -tc \
        "SELECT COUNT(*) FROM pg_database WHERE datname='$DB'" | tr -d ' ')
    if [ "$EXISTS" = "0" ]; then
        sudo -u postgres psql -c "CREATE DATABASE $DB OWNER $DB_USER;"
        echo "[2] База $DB создана"
    else
        echo "[2] База $DB уже существует"
    fi
    # Даём права
    sudo -u postgres psql -c "GRANT ALL PRIVILEGES ON DATABASE $DB TO $DB_USER;"
done

echo ""
echo "✓ PostgreSQL готов."
echo "  Запустите первые миграции:"
echo "    BRANCH=main  bash migrate.sh   # prod"
echo "    BRANCH=dev   bash migrate.sh   # dev"
echo "    BRANCH=test  bash migrate.sh   # test"
