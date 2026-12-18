# Execution Report — AI316B End-to-End DevOps Deployment & Observability

**Repository / Application:** TaskFlow (`React + Express + PostgreSQL + Redis`)  
**Environment:** Windows 11 + WSL2 (`Ubuntu 24.04.3 LTS`) + Docker Desktop (`29.8.2`) + VirtualBox (`7.2.16`) + Vagrant (`2.4.9`) + Kind (`v0.27.0`)  
**Final Verification Run ID:** `ssed-verify-20261218-071135` (`2026-12-18T07:13:15+0000`)  
**Final Score:** **38 / 38 Passed | 0 Failed | 0 Skipped — 100 / 100 points (100%)**

---

## 1. Completion Status of All Six Labs

| Lab | Topic | Status | Verification Score | Notes & Highlights |
| :--- | :--- | :--- | :--- | :--- |
| **Lab 1** | Multi-Container Networking & Reverse Proxy (Docker Compose & Nginx) | **Completed & Verified** | `9 / 9` (`18 / 18 pts`) | Multi-stage `frontend/Dockerfile` + pinned `backend/Dockerfile`, custom bridge `app-net`, internal `backend`/`postgres`/`redis`, Nginx forwarding headers |
| **Lab 2** | Container Registry & Ubuntu VM Deployment | **Completed & Verified** | `5 / 5` (`12 / 12 pts`) | `localhost:5000` (`registry:2`) with `ssed-frontend:1.0.0` & `ssed-backend:1.0.0`; Ubuntu 24.04 VM (`192.168.56.50`) via Vagrant/VirtualBox with `ufw` (`22/tcp`, `80/tcp`) |
| **Lab 3** | Infrastructure as Code (Terraform) | **Completed & Verified** | `6 / 6` (`15 / 15 pts`) | `./terraform` with `kreuzwerker/docker` + `hashicorp/random`, 12 tracked resources, `app_url` output (`http://localhost:8088`), zero-drift idempotency (`exit 0`), label change applied |
| **Lab 4** | Container Orchestration with Kubernetes (Kind) | **Completed & Verified** | `7 / 7` (`20 / 20 pts`) | Kind cluster `ssed-lab`, `./k8s` manifests with 3-replica `ssed-frontend`, `NodePort 30080`, internal `ClusterIP` services, live Pod chaos self-healing verified |
| **Lab 5** | Release Management with Helm Charts | **Completed & Verified** | `6 / 6` (`18 / 18 pts`) | `./helm/ssed-makeup` parameterized chart (`image.tag`, `replicaCount`, `service.port`), `helm lint --strict`, v1→v2→rollback(Rev 3)→uninstall verified manually & in sandbox |
| **Lab 6** | Observability, Alerting & Dashboards | **Completed & Verified** | `5 / 5` (`17 / 17 pts`) | Prometheus (`9090`), Grafana (`3001:3000`), Node Exporter (`9100`), cAdvisor (`8085`), 3 alert rules, 6-panel dashboard, and live outage simulation (`TaskFlowBackendDown` `FIRING`) |

---

## 2. Tools and Versions Used

| Tool / Component | Host / WSL2 Version | VM (`ssed-taskflow-vm`) Version |
| :--- | :--- | :--- |
| **OS / WSL2** | Windows 11 + WSL `2.6.3.0` (`Ubuntu 24.04`) | Ubuntu `24.04.3 LTS` |
| **Docker Engine** | `29.8.2` (Docker Desktop) | `29.1.3` (`docker.io`) |
| **Docker Compose** | `v5.5.1` | `2.40.3+ds1-0ubuntu1~24.04.1` |
| **Terraform** | `v1.10.5` (`kreuzwerker/docker ~> 3.0`, `hashicorp/random ~> 3.6`) | — |
| **Kubernetes / Kind** | `kubectl v1.36.1` / `kind v0.27.0` (`kindest/node:v1.32.2`) | — |
| **Helm** | `v3.17.1` | — |
| **Virtualization** | Oracle VirtualBox `7.2.16r174877`, Vagrant `2.4.9` | — |
| **Monitoring Stack** | `prom/prometheus:v2.55.1`, `grafana/grafana:11.4.0`, `prom/node-exporter:v1.8.2`, `gcr.io/cadvisor/cadvisor:v0.49.1` | — |
| **CLI Utilities** | `bash 5.2.21`, `jq-1.7`, `curl`, `ssh`, `ab` (`apache2-utils`), `git 2.43.0` / `2.51.0` | `ufw`, `curl`, `jq` |

---

## 3. Important Commands Executed

```bash
# Lab 1: Build and start multi-container stack cleanly
docker compose up -d --force-recreate --wait
docker exec ssed-ese-mock-frontend-1 nginx -t

# Lab 2: Local OCI registry, image publishing, and Ubuntu VM provisioning
docker run -d -p 5000:5000 --restart unless-stopped --name local-registry registry:2
docker build -t localhost:5000/ssed-backend:1.0.0 ./backend
docker build -t localhost:5000/ssed-frontend:1.0.0 ./frontend
docker push localhost:5000/ssed-backend:1.0.0
docker push localhost:5000/ssed-frontend:1.0.0
(cd vm && vagrant up)
./vm/deploy-vm.sh

# Lab 3: Terraform IaC lifecycle
terraform -chdir=./terraform fmt -recursive
terraform -chdir=./terraform init
terraform -chdir=./terraform validate
terraform -chdir=./terraform apply -auto-approve
terraform -chdir=./terraform plan -detailed-exitcode

# Lab 4: Kind cluster & Kubernetes manifests
./labs/lab4/setup-k8s.sh
kubectl get pods,svc,endpoints -o wide

# Lab 5: Helm chart lint & v1 -> v2 -> rollback -> uninstall lifecycle
docker build -t localhost:5000/ssed-frontend:2.0.0 ./frontend
docker push localhost:5000/ssed-frontend:2.0.0
kind load docker-image localhost:5000/ssed-frontend:2.0.0 --name ssed-lab
./labs/lab5/test-helm-lifecycle.sh

# Lab 6: Observability stack & safe outage incident simulation
docker compose -f ./monitoring/docker-compose.yml up -d
docker exec ssed-prometheus promtool check rules /etc/prometheus/alerts.yml
docker compose stop backend && sleep 21
REQUIRE_FIRING_ALERT=true ./verify.sh -c verify.env --suite lab6 --strict -v
docker compose up -d --force-recreate --wait

# Full end-to-end grading verification (after all final edits)
./verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml -v
```

---

## 4. Verification Results

Executed `./verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml` (`run_id`: `ssed-verify-20261218-071135`):

| Suite | Tests | Passed | Failed | Skipped | Points | Key Evidence |
| :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| `lab1` | `TC1.1`–`TC1.9` | 9 | 0 | 0 | `18 / 18` | Bridge `ssed-ese-mock_app-net`, 0 restarts, backend `3000` isolated from host, all 4 Nginx headers valid |
| `lab2` | `TC2.1`–`TC2.5` | 5 | 0 | 0 | `12 / 12` | SemVer `1.0.0` manifests in `localhost:5000`, `http://192.168.56.50:80` HTTP 200, ports `3000,3001,5432,6379` blocked by `ufw`, SSH container audit passed |
| `lab3` | `TC3.1`–`TC3.6` | 6 | 0 | 0 | `15 / 15` | 5 formatted `.tf` files, zero secrets, `validate` 0 errors, `plan -detailed-exitcode` exit `0`, 12 live resources in state |
| `lab4` | `TC4.1`–`TC4.7` | 7 | 0 | 0 | `20 / 20` | 3/3 `ssed-frontend` Pods ready, `NodePort 30080` + `ClusterIP` `ssed-backend-svc`, Pod kill self-healed to 3 ready replicas in `10s`, live HTTP 200 |
| `lab5` | `TC5.1`–`TC5.6` | 6 | 0 | 0 | `18 / 18` | `helm lint --strict` passed, dynamic `--set` verified, sandbox install (Rev 1) -> upgrade `2.0.0` (Rev 2) -> rollback `1.0.0` (Rev 3) -> uninstall (0 orphans) |
| `lab6` | `TC6.1`–`TC6.5` | 5 | 0 | 0 | `17 / 17` | 4 UP Prometheus targets (`cadvisor`, `node-exporter`, `prometheus`, `taskflow-backend`), 805 active series, 3 alert rules, Grafana datasource `OK` & 6-panel dashboard (`8` PromQL queries) |
| **Total** | **38** | **38** | **0** | **0** | **100 / 100** | **100% Pass** (`report.json` & `junit.xml` generated locally) |

- **Lab 6 Live Incident Verification (`REQUIRE_FIRING_ALERT=true`)**: Separately verified when stopping `backend`; `TaskFlowBackendDown` (`up{job="taskflow-backend"} == 0`) transitioned `pending` (`t+12s`) → `firing` (`t+21s`), passed `./verify.sh -c verify.env --suite lab6 --strict -v` (`17 / 17 pts`), was captured in [screenshots/lab6-prometheus-alerts-firing.png](screenshots/lab6-prometheus-alerts-firing.png), and auto-resolved upon restarting `backend`.

---

## 5. Application URLs and Local Ports

| Service / Component | Endpoint URL | Host Port | Scope & Notes |
| :--- | :--- | :--- | :--- |
| **Lab 1 TaskFlow (Nginx Proxy)** | `http://127.0.0.1` | `80` | Proxies `/` (React) and `/api/`, `/health` → `backend:3000` (internal) |
| **Lab 2 Local OCI Registry** | `http://localhost:5000/v2/_catalog` | `5000` | Stores `ssed-frontend:1.0.0`, `ssed-frontend:2.0.0`, `ssed-backend:1.0.0` |
| **Lab 2 Ubuntu VM TaskFlow** | `http://192.168.56.50` | `80` (VM) | VirtualBox Host-Only IP; `ufw` allows only `22/tcp` & `80/tcp` |
| **Lab 3 Terraform TaskFlow** | `http://localhost:8088` | `8088` | Provisioned via `./terraform` (`ssed-lab3-*` containers & `ssed-lab3-net`) |
| **Lab 4 Kubernetes TaskFlow** | `http://127.0.0.1:30080` | `30080` | Kind cluster `ssed-lab` `NodePort` (`ssed-frontend-svc` → 3 Pod endpoints) |
| **Lab 6 Prometheus UI & API** | `http://127.0.0.1:9090` | `9090` | Targets (`/targets`), Alerts (`/alerts`), PromQL Graph |
| **Lab 6 Grafana Dashboard** | `http://127.0.0.1:3001/d/taskflow-observability` | `3001` | Credentials: `admin` / `admin` (`3001:3000` avoids colliding with Lab 1 `TC1.7` host-port check on `3000`) |
| **Lab 6 cAdvisor & Node Exporter** | `http://127.0.0.1:8085`, `http://127.0.0.1:9100` | `8085`, `9100` | Scraped every `5s` by Prometheus |

---

## 6. Known Limitations and Design Choices

1. **Grafana Host Port Mapped to `3001:3000`**: When Lab 1 and Lab 6 run concurrently under `--suite all`, `TC1.7` checks that host port `127.0.0.1:3000` (`BACKEND_INTERNAL_PORT`) is closed. Publishing Grafana on `3001:3000` (with `GRAFANA_URL="http://127.0.0.1:3001"` in [verify.env](verify.env)) keeps host port `3000` closed while leaving Grafana accessible and all six labs passing simultaneously.
2. **cAdvisor Cgroup Labels on Docker Desktop WSL2**: Docker Desktop's containerd snapshotter + cgroup v2 reports container resource metrics under `id="/docker"` and CRI pod cgroup scopes without populating `name="ssed-..."` labels. Dashboard Panels 4 and 5 use `node-exporter` host metrics plus `id="/docker"` cAdvisor series so every panel displays live data.
3. **Terraform, VM, and Kind Cluster Preserved Live**: Terraform resources (`TF_EXPECT_DESTROYED=false`), the Vagrant/VirtualBox VM (`192.168.56.50`), and the Kind cluster (`ssed-lab`) remain active so every endpoint can be demonstrated immediately; Lab 5 Helm release tests cleanly uninstall after verification (`0` orphans).
4. **Local Secrets Excluded from Git**: `.env`, `terraform/terraform.tfstate*`, `.terraform/`, `.vagrant/`, private SSH keys (`/home/ubuntu/.ssh/ssed_vm_ed25519`), `report.json`, and `junit.xml` remain strictly local and gitignored.

---

## 7. Evidence Checklist for Practical Submission

- [x] Lab 1–6 individual `LAB_NOTES.md` files ([labs/lab1](labs/lab1/LAB_NOTES.md), [lab2](labs/lab2/LAB_NOTES.md), [lab3](labs/lab3/LAB_NOTES.md), [lab4](labs/lab4/LAB_NOTES.md), [lab5](labs/lab5/LAB_NOTES.md), [lab6](labs/lab6/LAB_NOTES.md))
- [x] Live Lab 1 TaskFlow UI screenshot ([screenshots/lab1-taskflow-ui.png](screenshots/lab1-taskflow-ui.png))
- [x] Live Lab 2 Ubuntu VM TaskFlow UI screenshot ([screenshots/lab2-vm-taskflow-ui.png](screenshots/lab2-vm-taskflow-ui.png))
- [x] Live Lab 3 Terraform TaskFlow UI screenshot ([screenshots/lab3-terraform-taskflow-ui.png](screenshots/lab3-terraform-taskflow-ui.png))
- [x] Live Lab 4 Kubernetes TaskFlow UI screenshot ([screenshots/lab4-k8s-taskflow-ui.png](screenshots/lab4-k8s-taskflow-ui.png))
- [x] Live Lab 6 Prometheus Targets UI screenshot ([screenshots/lab6-prometheus-targets.png](screenshots/lab6-prometheus-targets.png))
- [x] Live Lab 6 Prometheus `TaskFlowBackendDown` FIRING alert screenshot ([screenshots/lab6-prometheus-alerts-firing.png](screenshots/lab6-prometheus-alerts-firing.png))
- [x] Live Lab 6 Grafana Dashboard screenshots ([screenshots/lab6-grafana-dashboard.png](screenshots/lab6-grafana-dashboard.png), [screenshots/lab6-grafana-panels-bottom.png](screenshots/lab6-grafana-panels-bottom.png))
- [x] Full automated verification scorecard (`38 / 38 passed`, `100 / 100 points`, `0` skipped, `0` failed)
