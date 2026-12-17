# Practical Verification Summary — TaskFlow (SSED-ESE-Mock)

- **Student:** Nikhil Kumar (`2400291520159`)
- **Course:** AI316B – Software System Engineering and DevOps
- **Verification Reports:** `report.json`, `junit.xml` (`ssed-verify-20261217-105109`)

| Lab | Suite | Passed | Failed | Skipped | Marks |
| :---: | :--- | :---: | :---: | :---: | :---: |
| 1 | Docker Compose & Nginx | 9 | 0 | 0 | 18 / 18 |
| 2 | Registry & Local VM | 5 | 0 | 0 | 12 / 12 |
| 3 | Terraform IaC | 5 | 0 | 1* | 12 / 15 |
| 4 | Kubernetes | 7 | 0 | 0 | 20 / 20 |
| 5 | Helm Charts | 6 | 0 | 0 | 18 / 18 |
| 6 | Prometheus & Grafana | 5 | 0 | 0 | 17 / 17 |
| **Total** | **All Labs** | **37** | **0** | **1\*** | **97 / 100** |

\* `TC3.5` is skipped by `verify.sh` when `TF_EXPECT_DESTROYED=true` after `terraform destroy` (`terraform plan -detailed-exitcode` returned `0` prior to teardown).
