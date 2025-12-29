#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INIT_SCRIPT="$SCRIPT_DIR/init/init-vpn.sh"

echo "🔧 Делаем скрипты исполняемыми..."
chmod +x "$SCRIPT_DIR/init/"*.sh
chmod +x "$SCRIPT_DIR/scripts/"*.sh

if ! command -v docker-compose &> /dev/null && ! command -v docker compose &> /dev/null; then
  echo "❌ docker-compose не найден. Установите Docker и Docker Compose." >&2
  exit 1
fi

if command -v docker-compose &> /dev/null; then
  echo "🐳 Используется: docker-compose"
  DOCKER_COMPOSE_CMD=(docker-compose)
elif docker compose version &> /dev/null; then
  echo "🐳 Используется: docker compose"
  DOCKER_COMPOSE_CMD=(docker compose)
else
  echo "❌ Ни docker-compose, ни docker compose не найдены." >&2
  exit 1
fi

if [ "$#" -eq 0 ]; then
  echo "ℹ️  Запуск инициализации с параметрами по умолчанию..."
fi

echo "🚀 Запуск инициализации OpenVPN..."
"$INIT_SCRIPT" "$@"

echo "🐳 Запуск контейнеров через $DOCKER_COMPOSE..."
"${DOCKER_COMPOSE_CMD[@]}" up -d

echo "🛠  Установка управляющих команд в контейнер..."

sleep 2

if ! docker ps -q -f name=openvpn | grep -q .; then
  echo "❌ Контейнер 'openvpn' не запущен." >&2
  exit 1
fi

docker cp "$SCRIPT_DIR/scripts/add.sh" openvpn:/usr/local/bin/add
docker cp "$SCRIPT_DIR/scripts/del.sh" openvpn:/usr/local/bin/del
docker cp "$SCRIPT_DIR/scripts/list.sh" openvpn:/usr/local/bin/list

docker exec openvpn chmod +x /usr/local/bin/add /usr/local/bin/del /usr/local/bin/list

echo "✅ Управляющие команды установлены!"

echo "✅ Готово! OpenVPN запущен и готов к управлению."
echo "📁 Конфигурации клиентов: $SCRIPT_DIR/data/clients/"
echo
echo "Примеры использования:"
echo "  docker exec openvpn add <user>"
echo "  docker exec openvpn list"
echo "  docker exec openvpn del <user>"