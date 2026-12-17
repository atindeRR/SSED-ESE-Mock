#!/usr/bin/env bash
set -euo pipefail
tf() { terraform -chdir=terraform "$@"; }
tf fmt -recursive
tf init
tf validate
tf plan -out=initial.plan
tf apply initial.plan
tf output
tf state list
tf plan -detailed-exitcode
curl -fsS --retry 6 --retry-all-errors http://127.0.0.1:18088/health
tf plan -var=stage=updated -out=updated.plan
tf apply updated.plan
tf destroy -auto-approve -no-color 2>&1 | tee terraform/destroy.log
sed -i 's/^TF_EXPECT_DESTROYED=false/TF_EXPECT_DESTROYED=true/' verify.env
