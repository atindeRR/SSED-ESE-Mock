# Lab 3 Evidence: Terraform Infrastructure as Code

**Status:** Completed and Verified (5/5 Active Tests Passed, 0 Failed; TC3.5 Skipped after Teardown)

## Configuration File References
- [terraform/providers.tf](../../terraform/providers.tf)
- [terraform/variables.tf](../../terraform/variables.tf)
- [terraform/main.tf](../../terraform/main.tf)
- [terraform/outputs.tf](../../terraform/outputs.tf)
- [terraform/destroy.log](../../terraform/destroy.log)
- [verify.env](../../verify.env) (`TF_EXPECT_DESTROYED=true`)

## Commands Executed
```powershell
terraform -chdir=./terraform fmt -recursive
terraform -chdir=./terraform init
terraform -chdir=./terraform validate
terraform -chdir=./terraform plan
terraform -chdir=./terraform apply -auto-approve
terraform -chdir=./terraform state list
terraform -chdir=./terraform output
terraform -chdir=./terraform plan -detailed-exitcode   # Exit code: 0 (zero drift)
```
Modified `release_tier = "web-proxy-v2"` label in `terraform/main.tf`, then ran:
```powershell
terraform -chdir=./terraform fmt -recursive
terraform -chdir=./terraform plan
terraform -chdir=./terraform apply -auto-approve
terraform -chdir=./terraform state list
```
Teardown:
```bash
terraform -chdir=./terraform destroy -auto-approve -no-color 2>&1 | tee ./terraform/destroy.log
```
Verification:
```bash
bash verify.sh -c verify.env --suite lab3 --strict -v
```

## Actual Verification Results
- **Pre-teardown idempotency:** `terraform plan -detailed-exitcode` returned exit code `0` (`No changes. Your infrastructure matches the configuration.`).
- **Pre-teardown endpoint:** `http://localhost:8088/health` returned `{"status":"ok","postgres":"ok","redis":"ok"}`.
- **Verification Run ID:** `ssed-verify-20261217-205410`
- **Passed:** 5 | **Failed:** 0 | **Skipped:** 1 (`TC3.5` skipped because `TF_EXPECT_DESTROYED=true`)
  - `TC3.1`: PASS (2/2) — 4 `.tf` files; HCL formatting valid
  - `TC3.2`: PASS (2/2) — Zero hardcoded secrets; `.gitignore` excludes `.terraform/` and `*.tfstate`
  - `TC3.3`: PASS (3/3) — `terraform validate` passed (0 errors)
  - `TC3.4`: PASS (3/3) — HCL covers provider, compute/container, network, labels, and output
  - `TC3.6`: PASS (2/2) — Verified clean teardown (0 state resources + `destroy.log` confirmed `Destroy complete! Resources: 9 destroyed.`)

## Screenshot Checklist
- [ ] `terraform init` and `terraform validate`
- [ ] `terraform apply` and `terraform output`
- [ ] `terraform state list` and `terraform plan -detailed-exitcode` (exit code 0)
- [ ] `terraform destroy` output and `verify.sh --suite lab3 --strict -v`

## Written Answers (Simple English)

### 1. Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.
In **declarative** provisioning, we describe *what* infrastructure we want (networks, containers, ports, labels) in `.tf` files rather than writing step-by-step imperative shell commands. Terraform figures out the dependency graph and the actions needed to reach that desired state.
- **Providers** (such as `kreuzwerker/docker`) are plugins that translate Terraform resource blocks into actual API calls to the target platform (Docker Engine, AWS, VirtualBox, etc.).
- **The state file (`terraform.tfstate`)** maps the resource blocks in `.tf` files to real-world resource IDs, tracks metadata/dependencies, and lets Terraform detect drift and compute minimal diffs on future `plan` and `apply` runs.

### 2. What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?
1. **`terraform init`**: Initializes the working directory, configures the backend, and downloads the required provider plugins (creating `.terraform/` and `.terraform.lock.hcl`).
2. **`terraform plan`**: Refreshes state against live infrastructure, compares it with the `.tf` configuration, and prints a dry-run execution plan showing what will be created, updated, or destroyed without making changes.
3. **`terraform apply`**: Executes the approved plan via the provider APIs in dependency order and updates `terraform.tfstate` and outputs.
4. **`terraform destroy`**: Reads `terraform.tfstate` and deletes all Terraform-managed resources in reverse dependency order, leaving unrelated resources untouched.
