# Lab 3: Infrastructure Provisioning as Code (Terraform)

## Configuration Files
- `terraform/versions.tf` (`kreuzwerker/docker ~> 3.0`)
- `terraform/variables.tf` (parameterized inputs with `sensitive = true` for secrets)
- `terraform/main.tf` (`docker_network`, `docker_volume`, `docker_image`, `docker_container` with labels)
- `terraform/outputs.tf` (`app_url`, `network_name`, `frontend_container_name`)
- `terraform/destroy.log` (`Destroy complete! Resources: 8 destroyed.`)
- `verify.env` (`TF_EXPECT_DESTROYED=true`)

## Verification Output (`./verify.sh -c verify.env --suite lab3 -v`)
```text
[PASS] TC3.1  Terraform files present & pass strict HCL formatting check
[PASS] TC3.2  Zero hardcoded secrets/keys & state excluded via .gitignore
[PASS] TC3.3  Terraform init & validate pass with 0 errors
[PASS] TC3.4  HCL defines provider, compute/container, network, tags & out
[SKIP] TC3.5  SKIPPED: TF_EXPECT_DESTROYED=true; skipping live drift check (prior live plan -detailed-exitcode returned 0)
[PASS] TC3.6  Verified clean teardown (0 state resources + destroy log confirmed)
Passed : 5 | Failed : 0 | Skipped : 1 | Score : 12 / 15 points
```

## Written Answers

**1. Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.**
Terraform uses declarative HCL configuration files to describe the desired end-state of infrastructure rather than procedural provisioning steps, computing the dependency graph and changes automatically.
- **Providers:** Plugins (such as `kreuzwerker/docker`) that implement resource schemas and translate HCL definitions into API calls for the target platform.
- **State File (`terraform.tfstate`):** Tracks the mapping between HCL resource definitions and real-world resource IDs/attributes so Terraform can detect drift, plan incremental updates, and destroy managed resources safely.

**2. What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?**
- **`init`:** Initializes the working directory, sets up the state backend, and downloads required provider plugins and `.terraform.lock.hcl`.
- **`plan`:** Refreshes current state against live infrastructure, diffs it against `.tf` files, and outputs an execution preview without making changes.
- **`apply`:** Executes the planned create, update, or replace operations via provider APIs and records the updated state.
- **`destroy`:** Evaluates the reverse dependency order from state and removes all Terraform-managed resources.
