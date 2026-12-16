# Runtime verification results

Automated verification was run for all six labs on 2026-12-17. The total was **99/100 points**.

| Lab | Result |
| --- | ---: |
| Lab 1: Docker Compose and Nginx | 17/18 |
| Lab 2: Registry and VM | 12/12 |
| Lab 3: Terraform | 15/15 |
| Lab 4: Kubernetes | 20/20 |
| Lab 5: Helm lifecycle | 18/18 |
| Lab 6: Prometheus and Grafana | 17/17 |

Lab 1's only missed check tests whether host port 3000 is unused. An unrelated pre-existing Docker service on this computer already listens on that port. TaskFlow's backend container does not publish its port to the host, and the other Lab 1 checks passed.

Additional runtime evidence: Terraform created and cleanly destroyed its eight resources, Minikube reached 7/7 passing checks including frontend pod self-healing, Helm passed install/upgrade/rollback/uninstall, and the TaskFlow backend-unavailable Prometheus alert was observed in the `firing` state during a controlled incident simulation. The backend was then restarted and confirmed connected to PostgreSQL and Redis.

The local VM and Minikube profile were halted after verification to conserve memory. Docker Compose and the monitoring stack remain available; stop them with `docker compose --profile monitoring down` when finished. Before submitting, take the runtime screenshots requested by your course rubric using the commands in `SUBMISSION-GUIDE.md`.
