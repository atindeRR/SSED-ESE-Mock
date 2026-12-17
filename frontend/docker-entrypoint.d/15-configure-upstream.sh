#!/bin/sh
set -eu

CONF="/etc/nginx/conf.d/default.conf"
DNS_IP=$(awk '/^nameserver[[:space:]]+/ {print $2; exit}' /etc/resolv.conf 2>/dev/null || true)

if [ -n "${DNS_IP}" ]; then
  sed -i "s/resolver 127\.0\.0\.11/resolver ${DNS_IP}/" "${CONF}"
fi

if [ -n "${BACKEND_HOST:-}" ]; then
  sed -i "s/set \$backend_host backend;/set \$backend_host ${BACKEND_HOST};/" "${CONF}"
fi
