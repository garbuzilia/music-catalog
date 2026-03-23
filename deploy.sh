#!/bin/bash
set -e

DEPLOY_PATH="/opt/music_catalog"
ARTIFACT="music_catalog.tar.gz"
SERVICE_NAME="music_catalog"
BACKUP_PATH="/opt/music_catalog_backup"

if [ ! -f "$ARTIFACT" ]; then
    echo "ОШИБКА: артефакт $ARTIFACT не найден!"
    exit 1
fi

sudo mkdir -p "$DEPLOY_PATH"

if [ -d "$DEPLOY_PATH" ] && [ "$(ls -A $DEPLOY_PATH 2>/dev/null)" ]; then
    sudo cp -r "$DEPLOY_PATH" "$BACKUP_PATH" 2>/dev/null || true
fi

if sudo systemctl is-active --quiet "$SERVICE_NAME" 2>/dev/null; then
    sudo systemctl stop "$SERVICE_NAME"
fi

sudo tar -xzf "$ARTIFACT" -C "$DEPLOY_PATH"
sudo pip3 install --quiet -r "$DEPLOY_PATH/requirements.txt"

sudo systemctl daemon-reload
sudo systemctl enable "$SERVICE_NAME" 2>/dev/null || true
sudo systemctl start "$SERVICE_NAME"

sleep 2
if sudo systemctl is-active --quiet "$SERVICE_NAME"; then
    echo "Деплой завершён. Коммит: ${CI_COMMIT_SHORT_SHA:-local}"
else
    echo "ОШИБКА: сервис не запустился!"
    if [ -d "$BACKUP_PATH" ]; then
        sudo rm -rf "$DEPLOY_PATH"
        sudo mv "$BACKUP_PATH" "$DEPLOY_PATH"
        sudo systemctl start "$SERVICE_NAME"
    fi
    exit 1
fi
