"""Подключение к PostgreSQL. Параметры берутся из переменных окружения DB_NAME, DB_USER, DB_PASS, DB_HOST, DB_PORT."""

import os
import psycopg2
import psycopg2.extras

DB_CONFIG = {
    "dbname":   os.environ.get("DB_NAME",   "music_catalog_dev"),
    "user":     os.environ.get("DB_USER",   "music_user"),
    "password": os.environ.get("DB_PASS",   "music_pass"),
    "host":     os.environ.get("DB_HOST",   "localhost"),
    "port":     int(os.environ.get("DB_PORT", "5432")),
}


def get_connection():
    """Создаёт соединение с PostgreSQL по DB_CONFIG."""
    return psycopg2.connect(**DB_CONFIG)


def query(sql, params=None, fetchall=True):
    """Выполняет параметризованный SELECT. Возвращает список словарей или один словарь."""
    conn = get_connection()
    cur  = conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor)
    cur.execute(sql, params)
    result = cur.fetchall() if fetchall else cur.fetchone()
    conn.close()
    return result


def execute(sql, params=None):
    """Выполняет параметризованный INSERT/UPDATE/DELETE с автоматическим commit."""
    conn = get_connection()
    cur  = conn.cursor()
    cur.execute(sql, params)
    conn.commit()
    conn.close()
