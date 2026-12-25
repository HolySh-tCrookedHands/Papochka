#!/usr/bin/env bash
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOCK="$DIR/run/mysqld.sock"

if [ -S "$SOCK" ]; then
    mariadb-admin --socket="$SOCK" -u root shutdown
    echo "[+] Локальный сервер БД остановлен."
else
    echo "[-] Сервер не запущен."
fi

