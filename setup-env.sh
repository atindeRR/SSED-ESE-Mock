#!/usr/bin/env bash
set -euC
umask 077
sed -e "s/change_this_db_password/$(openssl rand -hex 24)/g" \
    -e "s/replace_with_a_long_random_secret/$(openssl rand -hex 32)/" \
    -e 's/\r$//' .env.example > .env
printf "GRAFANA_PASS=%s\n" "$(openssl rand -hex 24)" >> .env
