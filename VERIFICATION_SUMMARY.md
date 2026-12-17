# Verification Summary (Labs 1–4)

**Student Details:**
- **Name:** Shashi Ranjan
- **Roll Number:** 202401100400171
- **Branch:** CSE-AIML
- **Section:** C
- **GitHub Username:** `ShashiRanjan123-gif`
- **Docker Hub Username:** `shashi3669`

---

## Verification Results

| Lab | Suite | Passed / Total | Score | Notes | Evidence |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Lab 1** | `lab1` | **9 / 9** | 18 / 18 (100%) | Docker Compose, `app-net` bridge, Nginx reverse proxy headers, backend port isolation | [`evidence/lab1/verify-lab1.log`](evidence/lab1/verify-lab1.log) |
| **Lab 2** | `lab2` | **5 / 5** | 12 / 12 (100%) | Local registry `localhost:5000`, Ubuntu VM (`192.168.56.10`), UFW firewall, SSH runtime audit | [`evidence/lab2/verify-lab2.log`](evidence/lab2/verify-lab2.log) |
| **Lab 3** | `lab3` | **5 / 5** (non-skipped) | 12 / 15 (TC3.5 skipped post-destroy) | `fmt`, `init`, `validate`, `apply`, idempotency (`exit 0`), modify/reapply, `destroy.log` (`TF_EXPECT_DESTROYED=true`) | [`evidence/lab3/verify-lab3.log`](evidence/lab3/verify-lab3.log) |
| **Lab 4** | `lab4` (`--allow-destructive`) | **7 / 7** | 20 / 20 (100%) | Kind cluster `ssed-k8s`, 3 frontend replicas, NodePort `30080`, Pod deletion self-healing in 7s | [`evidence/lab4/verify-lab4.log`](evidence/lab4/verify-lab4.log) |

**Overall Verification (Labs 1–4):** **26 / 26** executed checks passed (100% pass rate on all executed checks; TC3.5 is intentionally skipped by `verify.sh` when `TF_EXPECT_DESTROYED=true`, and idempotency exit code `0` was verified prior to teardown in `evidence/lab3/idempotency-plan.txt`).

---

## Live Application Endpoints

- **Docker Compose (Lab 1):** `http://127.0.0.1:80` (`/health` → `{"status":"ok","postgres":"ok","redis":"ok"}`)
- **Ubuntu VM (Lab 2):** `http://192.168.56.10:80` (`/health` → `{"status":"ok","postgres":"ok","redis":"ok"}`)
- **Kubernetes (Lab 4):** `http://127.0.0.1:30080` (`/health` → `{"status":"ok","postgres":"ok","redis":"ok"}`)

---

## Evidence Directory Structure

- `evidence/lab1/`: `verify-lab1.log`, `compose-ps.txt`, `health.json`
- `evidence/lab2/`: `verify-lab2.log`, `vm-docker-ps.txt`, `vm-ufw-status.txt`, `vm-health.json`
- `evidence/lab3/`: `verify-lab3.log`, `health.json`, `state-list.txt`, `output.txt`, `idempotency-plan.txt`, `modify-apply.txt`, and `terraform/destroy.log`
- `evidence/lab4/`: `verify-lab4.log`, `k8s-pods.txt`, `k8s-svc.txt`, `k8s-health.json`
