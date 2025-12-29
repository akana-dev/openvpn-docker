#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if ! docker ps -q -f name=openvpn | grep -q .; then
  echo "❌ Контейнер 'openvpn' не запущен. Сначала выполните: docker-compose up -d"
  exit 1
fi

echo "📤 Копирование управляющих скриптов в контейнер..."

docker cp "$SCRIPT_DIR/add.sh" openvpn:/usr/local/bin/add
docker cp "$SCRIPT_DIR/del.sh" openvpn:/usr/local/bin/del
docker cp "$SCRIPT_DIR/list.sh" openvpn:/usr/local/bin/list

docker exec openvpn chmod +x /usr/local/bin/add /usr/local/bin/del /usr/local/bin/list

echo "✅ Готово! Команды доступны:"
echo "    docker exec openvpn add <user>"
echo "    docker exec openvpn del <user>"
echo "    docker exec openvpn list"