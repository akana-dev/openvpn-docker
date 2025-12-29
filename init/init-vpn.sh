#!/bin/bash

set -e

SCRIPT_DIR="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
DATA_DIR="$SCRIPT_DIR/../data"

get_public_ip() {
  ip route get 1.1.1.1 2>/dev/null | awk '{print $7; exit}' || echo "127.0.0.1"
}

OVPN_SERVER_CIDR="192.168.254.0/24"
OVPN_PUBLIC_ADDR=""
OVPN_PORT="1194"

show_help() {
  cat <<EOF
Использование: $0 [OPTIONS]

Опции:
  -s, --server CIDR      Указать внутреннюю сеть OpenVPN (например, 192.168.254.0/24)
  -d, --domain ADDR      Указать публичный домен или IP для клиентов
  -p, --port PORT        Указать порт (по умолчанию 1194)
  -h, --help             Показать справку

Примечание:
  - Если --domain не указан, будет использован публичный IP хоста.
  - Если --server не указан, используется 192.168.254.0/24.
EOF
  exit 0
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    -s|--server)
      OVPN_SERVER_CIDR="$2"
      shift 2
      ;;
    -d|--domain)
      OVPN_PUBLIC_ADDR="$2"
      shift 2
      ;;
    -p|--port)
      OVPN_PORT="$2"
      shift 2
      ;;
    -h|--help)
      show_help
      ;;
    *)
      echo "Неизвестный параметр: $1" >&2
      show_help
      ;;
  esac
done

if [ -z "$OVPN_PUBLIC_ADDR" ]; then
  OVPN_PUBLIC_ADDR=$(get_public_ip)
fi

cidr_to_netmask() {
  local cidr=$1
  case $cidr in
    0)  echo "0.0.0.0" ;;
    1)  echo "128.0.0.0" ;;
    2)  echo "192.0.0.0" ;;
    3)  echo "224.0.0.0" ;;
    4)  echo "240.0.0.0" ;;
    5)  echo "248.0.0.0" ;;
    6)  echo "252.0.0.0" ;;
    7)  echo "254.0.0.0" ;;
    8)  echo "255.0.0.0" ;;
    9)  echo "255.128.0.0" ;;
    10) echo "255.192.0.0" ;;
    11) echo "255.224.0.0" ;;
    12) echo "255.240.0.0" ;;
    13) echo "255.248.0.0" ;;
    14) echo "255.252.0.0" ;;
    15) echo "255.254.0.0" ;;
    16) echo "255.255.0.0" ;;
    17) echo "255.255.128.0" ;;
    18) echo "255.255.192.0" ;;
    19) echo "255.255.224.0" ;;
    20) echo "255.255.240.0" ;;
    21) echo "255.255.248.0" ;;
    22) echo "255.255.252.0" ;;
    23) echo "255.255.254.0" ;;
    24) echo "255.255.255.0" ;;
    25) echo "255.255.255.128" ;;
    26) echo "255.255.255.192" ;;
    27) echo "255.255.255.224" ;;
    28) echo "255.255.255.240" ;;
    29) echo "255.255.255.248" ;;
    30) echo "255.255.255.252" ;;
    31) echo "255.255.255.254" ;;
    32) echo "255.255.255.255" ;;
    *)  echo "255.255.255.0" ;; 
  esac
}

OVPN_NETWORK=$(echo "$OVPN_SERVER_CIDR" | cut -d'/' -f1)
OVPN_MASK=$(cidr_to_netmask "$(echo "$OVPN_SERVER_CIDR" | cut -d'/' -f2)")

echo "⚙️  Внутренняя сеть OpenVPN: $OVPN_SERVER_CIDR ($OVPN_NETWORK $OVPN_MASK)"
echo "🌐 Публичный адрес для клиентов: $OVPN_PUBLIC_ADDR"
echo "🚪 Порт: $OVPN_PORT"

mkdir -p "$DATA_DIR"

if [ -f "$DATA_DIR/ovpn_env.sh" ]; then
  echo "⚠️  OpenVPN уже инициализирован. Удалите $DATA_DIR, если нужно переинициализировать."
  exit 1
fi

echo "🔄 Генерация конфигурации OpenVPN..."
docker run --rm \
  -v "$DATA_DIR:/etc/openvpn" \
  --cap-add=NET_ADMIN \
  kylemanna/openvpn \
  ovpn_genconfig -u "udp://$OVPN_PUBLIC_ADDR:$OVPN_PORT"

echo "🔧 Подмена внутренней сети на $OVPN_SERVER_CIDR..."
sed -i "s/^server .*/server $OVPN_NETWORK $OVPN_MASK/" "$DATA_DIR/openvpn.conf"

echo "🔐 Инициализация PKI (без пароля)..."
docker run --rm \
  -v "$DATA_DIR:/etc/openvpn" \
  kylemanna/openvpn \
  bash -c "
    echo 'yes' | ovpn_initpki nopass
  "

echo "✅ Инициализация завершена!"