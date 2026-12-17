#!/usr/bin/env bash
set -eu
bash verify.sh -c verify.env --suite all --strict --json report.json --junit junit.xml "$@"
