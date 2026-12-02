#!/bin/sh
set -eu

root=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
certificate="$root/sample.pem"

usage() {
    printf 'Usage: %s {https|http|http-pass|https-pass|tlsni|tlsni-pass|tls-pass|tcp}\n' "$0" >&2
    exit 2
}

request() {
    scheme=$1
    host=$2
    port=$3
    ip=$4
    shift 4

    exec curl --disable --noproxy '*' --silent --show-error --fail-with-body \
        --max-time 8 --resolve "$host:$port:$ip" "$@" \
        "$scheme://$host:$port/hello/braulio/22"
}

[ "$#" -eq 1 ] || usage

case "$1" in
    https)
        request https secureweb.com 3443 127.0.0.1 --cacert "$certificate"
        ;;
    http)
        request http web.com 3080 127.0.0.1
        ;;
    https-pass)
      request https secureweb.com 6697 127.0.0.4 --cacert "$certificate"
      ;;
    http-pass)
      request http web.com 3080 127.0.0.5
      ;;
    tlsni)
        exec nc -n --ssl --ssl-verify --ssl-trustfile "$certificate" \
            --ssl-servername tcp.com 127.0.0.1 3443
        ;;
    tlsni-pass)
        exec nc -n --ssl --ssl-verify --ssl-trustfile "$certificate" \
            --ssl-servername tcp.com 127.0.0.2 6697
        ;;
    tls-pass)
        exec openssl s_client -quiet -noservername -connect 127.0.0.2:6697 \
            -CAfile "$certificate" -verify_return_error -verify_ip 127.0.0.2
        ;;
    tcp)
      exec nc -n 127.0.0.3 3080
      ;;
    *)
        usage
        ;;
esac
