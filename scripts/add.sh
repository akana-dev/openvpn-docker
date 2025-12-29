#!/bin/bash
set -e

if [ "$#" -ne 1 ]; then
  echo "Использование: add <client_name>" >&2
  exit 1
fi

CLIENT_NAME="$1"
CLIENTS_DIR="/etc/openvpn/clients"

if [[ ! "$CLIENT_NAME" =~ ^[a-zA-Z0-9._-]+$ ]]; then
  echo "❌ Имя может содержать только буквы, цифры, '.', '_', '-'" >&2
  exit 1
fi

mkdir -p "$CLIENTS_DIR"

if [ -f "/etc/openvpn/pki/issued/$CLIENT_NAME.crt" ]; then
  echo "⚠️  Клиент '$CLIENT_NAME' уже существует."
  exit 1
fi

echo "🔑 Генерация сертификата..."
easyrsa build-client-full "$CLIENT_NAME" nopass

echo "📄 Генерация .ovpn..."
ovpn_getclient "$CLIENT_NAME" > "$CLIENTS_DIR/$CLIENT_NAME.ovpn"

echo "✅ Клиент '$CLIENT_NAME' создан."
echo "📁 Файл: $CLIENTS_DIR/$CLIENT_NAME.ovpn"