#!/bin/bash

set -e

CLIENTS_DIR="/etc/openvpn/clients"
PKI_ISSUED="/etc/openvpn/pki/issued"
PKI_REVOKED="/etc/openvpn/pki/index.txt"

printf "%-20s | %-10s | %-20s | %s\n" "Клиент" "Статус" "Создан (UTC)" "Размер"
printf "%s\n" "----------------------------------------------------------------"

[ ! -d "$CLIENTS_DIR" ] && { echo "Нет клиентов."; exit 0; }

shopt -s nullglob
ovpn_files=("$CLIENTS_DIR"/*.ovpn)
[ "${#ovpn_files[@]}" -eq 0 ] && { echo "Нет клиентов."; exit 0; }

for ovpn_file in "${ovpn_files[@]}"; do
  client_name=$(basename "$ovpn_file" .ovpn)
  crt_file="$PKI_ISSUED/$client_name.crt"

  status="active"
  [ -f "$PKI_REVOKED" ] && grep -q "^R.*$client_name$" "$PKI_REVOKED" && status="revoked"

  cert_date="N/A"
  if [ -f "$crt_file" ]; then
    cert_date=$(openssl x509 -in "$crt_file" -noout -startdate 2>/dev/null | cut -d= -f2-)
  fi

  file_size_kb="N/A"
  if [ -f "$ovpn_file" ]; then
    size=$(stat -c%s "$ovpn_file" 2>/dev/null || stat -f%z "$ovpn_file" 2>/dev/null || echo 0)
    [ "$size" -gt 0 ] && file_size_kb="$(( (size + 1023) / 1024 ))K"
  fi

  printf "%-20s | %-10s | %-20s | %s\n" "$client_name" "$status" "$cert_date" "$file_size_kb"
done