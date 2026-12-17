# System Audit Report — TaskFlow (`SSED-ESE-Mock`)

## 1. Host Hardware & Operating System

| Component | Detected Value | Requirement | Status |
| :--- | :--- | :--- | :--- |
| **Host OS** | Microsoft Windows 11 Home Single Language (`10.0.26200`, 64-bit) | Windows 11 + WSL2 Ubuntu + Docker Desktop | Pass |
| **WSL2 Distribution** | Ubuntu 24.04.3 LTS (`Noble Numbat`), WSL v2 | Ubuntu 22.04 / 24.04 LTS | Pass |
| **CPU** | 13th Gen Intel Core i3-1315U (6 Cores / 8 Logical Processors) | 4+ cores | Pass |
| **Hardware Virtualization** | `HypervisorPresent: True` (WSL2 / Windows Hypervisor active) | VT-x / AMD-V enabled | Pass |
| **RAM** | 8 GB physical (`7.75 GiB` usable; `3.7 GiB` + `1.0 GiB` swap in WSL2) | 8 GB min (16 GB rec.) | Pass (Tight — sized VM/K8s conservatively) |
| **Free Disk Space** | ~214 GiB free on `C:` (`230,007,201,792` bytes) | 30–50 GB free SSD | Pass |

### Environment Evaluation
WSL2 (`Ubuntu 24.04.3 LTS`) paired with **Docker Desktop (WSL2 backend)** is the optimal execution environment on this Windows 11 Home host because:
1. `verify.sh` requires GNU Bash 4.3+, Unix `grep`/`awk`/`sed`/`timeout`, `/dev/tcp` probes, `curl`, `jq`, and `openssh-client`, which run natively in WSL2 Ubuntu without MSYS2 path-translation or CRLF issues.
2. Docker Desktop shares its Linux engine (`v29.8.2`) directly into WSL2 Ubuntu via `/var/run/docker.sock`.
3. Note: Git for Windows had `core.autocrlf = true`, which checked out `verify.sh` and `verify.env` with CRLF endings. Local repo `core.autocrlf` was set to `input` and existing LF-tracked files normalized back to LF.

---

## 2. Installed Software & Version Matrix

### WSL2 Ubuntu (`Ubuntu 24.04.3 LTS`) — Primary Verification Environment

| Tool | Status | Installed Version / Path | Notes |
| :--- | :--- | :--- | :--- |
| **GNU Bash** | Pre-installed | `5.2.21(1)-release` (`/usr/bin/bash`) | Exceeds 4.3+ |
| **Git** | Pre-installed | `2.43.0` (`/usr/bin/git`) | Repo also uses Windows Git `2.45.1` |
| **curl** | Pre-installed | `8.5.0` (`/usr/bin/curl`) | TLS + HTTP/2 |
| **OpenSSH** | Pre-installed | `OpenSSH_9.6p1` (`/usr/bin/ssh`) | Client + `ssh-keygen` |
| **Docker Engine / CLI** | Integrated | `29.8.2` (`/usr/bin/docker`, `/var/run/docker.sock`) | WSL2 integration enabled for `Ubuntu`; `insecure-registries` configured |
| **Docker Compose v2** | Integrated | `v5.5.1` (`docker compose`) | Integrated with Docker Desktop |
| **Node.js & npm** | Installed (NodeSource) | `v22.24.0` LTS / `npm 10.9.9` | Installed for native WSL2 builds/checks |
| **jq** | Installed (`apt`) | `jq-1.7` | Required by `verify.sh` |
| **Nginx** | Installed (`apt`) | `nginx/1.24.0 (Ubuntu)` | System service stopped & disabled so port `80` stays free for Lab 1 container |
| **ApacheBench (`ab`)** | Installed (`apache2-utils`) | `2.3` | Load testing tool for Lab 6 |
| **Terraform CLI** | Installed (HashiCorp `apt`) | `v1.17.3` | Exceeds v1.9+ |
| **kubectl** | Installed (`dl.k8s.io`) | `v1.38.0` | Kubernetes CLI |
| **Helm** | Installed (`get-helm-3`) | `v3.22.2` | Exceeds v3+ |
| **Kind** | Installed (`kind.sigs.k8s.io`) | `v0.33.0` | Lightweight local Kubernetes cluster in Docker |

### Windows Host Tools

| Tool | Status | Installed Version / Path |
| :--- | :--- | :--- |
| **Git for Windows** | Pre-installed | `2.45.1.windows.1` |
| **Node.js & npm (Windows)** | Pre-installed | `v24.13.0` / `11.6.2` |
| **Docker Desktop** | Pre-installed | Engine `29.8.2`, Compose `v5.5.1` |
| **Oracle VirtualBox** | Pre-installed | `7.2.16r174877` (`C:\Program Files\Oracle\VirtualBox\VBoxManage.exe`) |
| **HashiCorp Vagrant** | Pre-installed | `2.4.9` (`C:\Program Files\Vagrant\bin\vagrant.exe`); `ubuntu/jammy64` box cached |
| **kubectl (Windows)** | Pre-installed | `v1.36.1` |
| **OpenSSH (Windows)** | Pre-installed | `OpenSSH_for_Windows_9.5p2` |

---

## 3. Port Availability & Docker Configuration

- **Host Listening Ports Checked**: `80`, `3000`, `3001`, `5000`, `5432`, `6379`, `8080`, `8081`, `8085`, `9090`, `9100`, `30080` — all free prior to lab startup.
- **Docker `daemon.json`** (`%USERPROFILE%\.docker\daemon.json`):
  - Configured `"insecure-registries": ["localhost:5000", "host.docker.internal:5000"]`.
- **Docker Desktop WSL2 Integration** (`%APPDATA%\Docker\settings-store.json`):
  - Enabled `"EnableIntegrationWithDefaultWslDistro": true` and `"IntegratedWslDistros": ["Ubuntu"]`.
- **Existing Unrelated VMs Preserved**: 4 pre-existing VirtualBox VMs (`web-server-vagrant_*`, `ubuntu_*`, `ssed_*`, `LinuxServerAssignment`) left untouched.
