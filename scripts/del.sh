#!/bin/bash
set -e

if [ "$#" -ne 1 ]; then
  echo "Использование: del <client_name>" >&2
  exit 1
fi

CLIENT_NAME="$1"
CLIENTS_DIR="/etc/openvpn/clients"

if [[ ! "$CLIENT_NAME" =~ ^[a-zA-Z0-9._-]+$ ]]; then
  echo "❌ Некорректное имя клиента." >&2
  exit 1
fi

if [ -f "/etc/openvpn/pki/issued/$CLIENT_NAME.crt" ]; then
  echo "🧹 Отзыв сертификата..."
  echo "yes" | easyrsa revoke "$CLIENT_NAME"
  easyrsa gen-crl
  cp /etc/openvpn/pki/crl.pem /etc/openvpn/crl.pem
  chmod 644 /etc/openvpn/crl.pem
fi

rm -f "$CLIENTS_DIR/$CLIENT_NAME.ovpn"
echo "✅ Клиент '$CLIENT_NAME' удалён."