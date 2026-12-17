# Lab 3 - Infrastructure as Code with Terraform

Result: live stack **6/6 PASS** (`evidence/lab3/verify-lab3-live.log`); after teardown **5 PASS + 1 SKIP** (`evidence/lab3/verify-lab3.log`, TC3.5 skipped because `TF_EXPECT_DESTROYED=true`).

## Implementation

Files in `terraform/`:

- `main.tf`
  - `terraform` block with `required_providers` for `kreuzwerker/docker ~> 3.0`.
  - `provider "docker" { host = var.docker_host }` (default `npipe:////./pipe/dockerDesktopLinuxEngine` on Docker Desktop for Windows).
  - `docker_network "app_net"`: bridge network `ssed-tf-net`, with `labels` blocks.
  - `docker_container "postgres"`: `postgres:16-alpine`, env from variables, mounts `../backend/db/init.sql`, health check, joins `ssed-tf-net`, no host ports.
  - `docker_container "redis"`: `redis:7-alpine`, health check, joins `ssed-tf-net`.
  - `docker_container "backend"`: `localhost:5000/ssed-backend:1.0.0`, env with `DATABASE_URL`, `REDIS_URL`, `JWT_SECRET`, health check, joins `ssed-tf-net`.
  - `docker_container "frontend"`: `localhost:5000/ssed-frontend:1.0.0`, `BACKEND_HOST=ssed-tf-backend`, publishes `8090:80` (separate from Lab 1 port 80), joins `ssed-tf-net`.
  - All containers have `labels` (`project`, `managed_by`, `owner`).
- `variables.tf`: configurable endpoint, project prefix, owner label, port, images, DB settings (sensitive).
- `outputs.tf`: `app_url` (`http://localhost:8090`), `frontend_port`, `network_name`, `frontend_container_name`, `backend_container_name`.
- `terraform/destroy.log`: actual `terraform destroy` output showing `Destroy complete! Resources: 5 destroyed.`
- `.gitignore` (root) excludes `.terraform/`, `*.tfstate`, `*.tfstate.*`; `.terraform.lock.hcl` is tracked.

## Workflow executed

```bash
export PATH="/c/Users/HP/Desktop/MOCKSSED/tools:$PATH"
terraform -chdir=./terraform fmt -recursive
terraform -chdir=./terraform init
terraform -chdir=./terraform validate
terraform -chdir=./terraform plan -out=tfplan
terraform -chdir=./terraform apply -auto-approve tfplan
terraform -chdir=./terraform state list
terraform -chdir=./terraform output -json
terraform -chdir=./terraform plan -detailed-exitcode    # exit 0 = zero drift
# label change on the owner label, reviewed plan, then apply
terraform -chdir=./terraform plan -detailed-exitcode -var 'owner=Sunny6ara-Lab3-Updated'  # exit 0
terraform -chdir=./terraform destroy -auto-approve 2>&1 | tee ./terraform/destroy.log
```

- After the label change, the default `owner` value in `variables.tf` was updated to `Sunny6ara-Lab3-Updated` so `verify.sh` (which runs without `-var`) sees zero drift. The plan returned exit code 0 (idempotent).
- Live app test: `http://127.0.0.1:8090/` returned 200, `/health` returned ok, register and login worked.
- Teardown: 5 resources destroyed, state is empty, `TF_EXPECT_DESTROYED=true` set in `verify.env`.
- Evidence files: `terraform-plan.log`, `terraform-apply.log`, `terraform-idempotency.log`, `terraform-label-change-plan.log`, `terraform-label-change-apply.log`, `terraform-idempotency-after-update.log`, `terraform-outputs.json`, `verify-lab3-live.log`, `verify-lab3.log`.

## Verification checks

| Test | Check | Result |
| :--- | :--- | :--- |
| TC3.1 | `.tf` files exist and `terraform fmt -check -recursive` passes | PASS |
| TC3.2 | No hardcoded cloud secrets/private keys; `.gitignore` covers state | PASS |
| TC3.3 | `terraform init -backend=false` and `terraform validate -json` valid | PASS |
| TC3.4 | HCL has provider, container resource, network resource, labels and endpoint output | PASS |
| TC3.5 | `terraform plan -detailed-exitcode` returns 0 (live run) | PASS live / SKIP after destroy |
| TC3.6 | Either live state with valid endpoint or clean 0-resource state + destroy log | PASS |

## Written Question 1: How does Terraform support declarative provisioning? What are providers and the state file?

- **Declarative:** you write what you want (for example "one docker network named ssed-tf-net and four containers with these images, labels and ports"). Terraform works out the order and the API calls needed to reach that state. You do not write the steps.
- **Providers:** plugins that translate Terraform resources into API calls for a target platform. Here `kreuzwerker/docker` talks to the Docker Engine API on Windows named pipe. Terraform downloads it on `terraform init`.
- **State file:** a JSON record of the real resources Terraform created and their attributes/IDs. Terraform compares the desired configuration with the state to build a plan. It also tracks dependencies, detects drift, and knows what to update or destroy. The state can contain sensitive values, so it must not be committed to Git.

## Written Question 2: What happens in init, plan, apply and destroy?

- **init:** initializes the working directory. Reads provider requirements, downloads provider plugins, writes `.terraform.lock.hcl`, and sets up the backend.
- **plan:** refreshes the state from the real infrastructure, compares it with the configuration, and shows what will be added, changed or destroyed. With `-detailed-exitcode`, exit code 0 means no changes, 2 means changes are planned.
- **apply:** executes the planned changes in dependency order through the provider. It creates/updates/destroys resources and updates the state file. Outputs are printed.
- **destroy:** reads the state, builds a plan that removes all managed resources in reverse dependency order, calls the provider to delete them, and removes them from the state.
