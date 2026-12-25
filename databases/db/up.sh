#!/usr/bin/env bash
set -e

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_DIR="$DIR/data"
RUN_DIR="$DIR/run"
PORT=3307

mkdir -p "$DATA_DIR" "$RUN_DIR"

# Если папки с системными таблицами еще нет — инициализируем и заливаем init.sql
if [ ! -d "$DATA_DIR/mysql" ]; then
    echo "[*] Инициализация новой БД в $DATA_DIR..."
    mariadb-install-db --user="$USER" --basedir=/usr --datadir="$DATA_DIR" --auth-root-authentication-method=normal > /dev/null
    FIRST_RUN=1
fi

# Запускаем демон, если он еще не запущен
if [ ! -f "$RUN_DIR/mysqld.pid" ] || ! kill -0 "$(cat "$RUN_DIR/mysqld.pid")" 2>/dev/null; then
    echo "[*] Запуск mariadbd на порту $PORT..."
    mariadbd \
        --datadir="$DATA_DIR" \
        --socket="$RUN_DIR/mysqld.sock" \
        --pid-file="$RUN_DIR/mysqld.pid" \
        --port=$PORT \
        --bind-address=127.0.0.1 \
        --log-error="$RUN_DIR/error.log" &
    
    # Ждем готовности сокета
    while [ ! -S "$RUN_DIR/mysqld.sock" ]; do sleep 0.2; done
fi

if [ "$FIRST_RUN" = "1" ] && [ -f "$DIR/init.sql" ]; then
    echo "[*] Применение init.sql..."
    mariadb --socket="$RUN_DIR/mysqld.sock" -u root < "$DIR/init.sql"
fi

echo "[+] БД papochka_db готова! Подключение: mariadb --socket=$RUN_DIR/mysqld.sock -u root papochka_db"

