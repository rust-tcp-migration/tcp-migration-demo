#!/bin/sh
set -eu

root=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
config="$root/openssl.cnf"
umask 077
scratch=$(mktemp -d "$root/.sample-certs.XXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
trap 'exit 1' HUP INT TERM

openssl req -x509 -days 3650 -newkey rsa:4096 -nodes -sha256 \
    -config "$config" -extensions v3_ca -subj '/CN=Demo RSA CA' \
    -keyout "$scratch/ca.key" -out "$scratch/ca.cert"

openssl req -new -newkey rsa:3072 -nodes -sha256 \
    -subj '/CN=Demo RSA intermediate' \
    -keyout "$scratch/inter.key" -out "$scratch/inter.req"
openssl x509 -req -in "$scratch/inter.req" -days 3650 -sha256 \
    -CA "$scratch/ca.cert" -CAkey "$scratch/ca.key" -CAcreateserial \
    -extfile "$config" -extensions v3_inter -out "$scratch/inter.cert"

openssl req -new -newkey rsa:2048 -nodes -sha256 \
    -subj '/CN=secureweb.com' \
    -keyout "$scratch/sample.rsa" -out "$scratch/server.req"
openssl x509 -req -in "$scratch/server.req" -days 2000 -sha256 \
    -CA "$scratch/inter.cert" -CAkey "$scratch/inter.key" -CAcreateserial \
    -extfile "$config" -extensions v3_end -out "$scratch/server.cert"

openssl verify -x509_strict -CAfile "$scratch/ca.cert" \
    -untrusted "$scratch/inter.cert" "$scratch/server.cert"
cat "$scratch/server.cert" "$scratch/inter.cert" "$scratch/ca.cert" > "$scratch/sample.pem"
chmod 644 "$scratch/sample.pem"
mv -- "$scratch/sample.pem" "$scratch/sample.rsa" "$root/"
