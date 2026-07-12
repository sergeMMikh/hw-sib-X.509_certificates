#!/usr/bin/env bash
set -Eeuo pipefail

readonly CA_SERVER_DAYS=4096
readonly CLIENT_DAYS=1
readonly DOMAIN="netology.local"
readonly CERT_DIR="${CERT_DIR:-$(pwd)/certificates}"
readonly NGINX_CERT_DIR="${NGINX_CERT_DIR:-/etc/nginx/certs}"

command -v openssl >/dev/null || { echo "Ошибка: openssl не установлен." >&2; exit 1; }

read -r -s -p "Введите общий пароль сертификатов: " CERT_PASSWORD
echo
[[ -n "$CERT_PASSWORD" ]] || { echo "Ошибка: пароль не может быть пустым." >&2; exit 1; }
export CERT_PASSWORD
trap 'unset CERT_PASSWORD' EXIT

mkdir -p "$CERT_DIR"
chmod 700 "$CERT_DIR"

openssl genrsa -aes256 -passout env:CERT_PASSWORD -out "$CERT_DIR/ca.key" 4096
openssl req -new -x509 -sha256 -days "$CA_SERVER_DAYS" \
  -key "$CERT_DIR/ca.key" -passin env:CERT_PASSWORD \
  -out "$CERT_DIR/ca.crt" \
  -subj "/C=RU/ST=Moscow/L=Moscow/O=Netology/OU=Security/CN=$DOMAIN"

# Ключ сервера не шифруется: nginx должен запускаться без ручного ввода пароля.
openssl genrsa -out "$CERT_DIR/server.key" 4096
openssl req -new -sha256 -key "$CERT_DIR/server.key" \
  -out "$CERT_DIR/server.csr" \
  -subj "/C=RU/ST=Moscow/L=Moscow/O=Security/OU=Security/CN=$DOMAIN" \
  -addext "subjectAltName=DNS:$DOMAIN"
openssl x509 -req -sha256 -days "$CA_SERVER_DAYS" \
  -in "$CERT_DIR/server.csr" -CA "$CERT_DIR/ca.crt" \
  -CAkey "$CERT_DIR/ca.key" -passin env:CERT_PASSWORD -CAcreateserial \
  -out "$CERT_DIR/server.crt" \
  -extfile <(printf 'subjectAltName=DNS:%s\n' "$DOMAIN")

openssl genrsa -aes256 -passout env:CERT_PASSWORD -out "$CERT_DIR/client.key" 4096
openssl req -new -sha256 -key "$CERT_DIR/client.key" -passin env:CERT_PASSWORD \
  -out "$CERT_DIR/client.csr" \
  -subj "/C=RU/ST=Moscow/L=Moscow/O=Netology/OU=Security/CN=student/emailAddress=student@netology.local"
openssl x509 -req -sha256 -days "$CLIENT_DAYS" \
  -in "$CERT_DIR/client.csr" -CA "$CERT_DIR/ca.crt" \
  -CAkey "$CERT_DIR/ca.key" -passin env:CERT_PASSWORD -CAcreateserial \
  -out "$CERT_DIR/client.crt"
openssl pkcs12 -export -passin env:CERT_PASSWORD -passout env:CERT_PASSWORD \
  -out "$CERT_DIR/client.pfx" -inkey "$CERT_DIR/client.key" \
  -in "$CERT_DIR/client.crt" -certfile "$CERT_DIR/ca.crt"

sudo install -d -m 700 "$NGINX_CERT_DIR"
sudo install -m 600 "$CERT_DIR/server.key" "$NGINX_CERT_DIR/server.key"
sudo install -m 644 "$CERT_DIR/server.crt" "$NGINX_CERT_DIR/server.crt"
sudo install -m 644 "$CERT_DIR/ca.crt" "$NGINX_CERT_DIR/ca.crt"

echo "CA и серверный сертификат выпущены на $CA_SERVER_DAYS дней."
echo "Клиентский сертификат выпущен на $CLIENT_DAYS сутки."
echo "Клиентский PFX: $CERT_DIR/client.pfx"
echo "Сертификаты nginx: $NGINX_CERT_DIR"
