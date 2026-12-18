# TaskFlow DevOps End-to-End Deployment and Observability

A complete, production-structured DevOps implementation of **TaskFlow** (`React + Express + PostgreSQL + Redis`) for **AI316B – Software System Engineering and DevOps**, spanning containerization, Nginx reverse proxying, private registry publishing, hardened Linux VM deployment, Terraform Infrastructure as Code, Kubernetes orchestration, Helm release management, and Prometheus + Grafana observability.

> **Verification Status:** `38 / 38` automated tests passing (`100 / 100 points` under `--strict --allow-destructive`) across all six labs concurrently.

---

## Table of Contents

- [1. Project Overview](#1-project-overview)
- [2. Architecture and Tech Stack](#2-architecture-and-tech-stack)
- [3. Repository Structure](#3-repository-structure)
- [4. Lab Implementations](#4-lab-implementations)
  - [Lab 1 Multi-Container Networking and Reverse Proxy](#lab-1-multi-container-networking-and-reverse-proxy)
  - [Lab 2 Container Registry and Ubuntu VM Deployment](#lab-2-container-registry-and-ubuntu-vm-deployment)
  - [Lab 3 Infrastructure as Code with Terraform](#lab-3-infrastructure-as-code-with-terraform)
  - [Lab 4 Kubernetes Orchestration and Self-Healing](#lab-4-kubernetes-orchestration-and-self-healing)
  - [Lab 5 Helm Chart Packaging and Release Lifecycle](#lab-5-helm-chart-packaging-and-release-lifecycle)
  - [Lab 6 Observability with Prometheus and Grafana](#lab-6-observability-with-prometheus-and-grafana)
- [5. Automated Verification Results](#5-automated-verification-results)
- [6. Live Screenshots](#6-live-screenshots)
- [7. Endpoints and Port Allocation](#7-endpoints-and-port-allocation)
- [8. Quick Start Guide](#8-quick-start-guide)
- [9. Documentation and Reports](#9-documentation-and-reports)

---

## 1. Project Overview

TaskFlow is a full-stack task management web application backed by JWT authentication, PostgreSQL persistence, Redis response caching (`30s` TTL), and built-in Prometheus telemetry (`GET /metrics` and `GET /health`). This repository implements six progressive DevOps stages—from local multi-container networking to Kubernetes/Helm delivery and live alerting—each validated with automated tests in [verify.sh](verify.sh).

---

## 2. Architecture and Tech Stack

| Layer | Technology | Role |
| :--- | :--- | :--- |
| **Frontend & Proxy** | React 18, Vite 5, Nginx (`1.27-alpine`) | Serves compiled SPA static assets and reverse-proxies `/api/` & `/health` with forwarding headers |
| **Backend API** | Node.js `22-alpine`, Express 4 | REST API (`3000` internal only), JWT auth, Redis read-through cache, Prometheus `/metrics` |
| **Data & Cache** | PostgreSQL `16-alpine`, Redis `7-alpine` | Relational storage (`users`, `tasks`) + cache invalidation on writes |
| **Registry & VM** | OCI `registry:2`, VirtualBox, Vagrant, Ubuntu 24.04, `ufw` | SemVer (`1.0.0`, `2.0.0`) image distribution and firewall-hardened VM deployment |
| **IaC** | Terraform `v1.10.5` (`kreuzwerker/docker`, `hashicorp/random`) | Declarative provisioning of networks, volumes, ephemeral secrets, and containers |
| **Orchestration & Packaging** | Kind (`v0.27.0`), Kubernetes `v1.32.2`, Helm `v3.17.1` | 3-replica resilient deployment, NodePort/ClusterIP networking, versioned upgrades & rollbacks |
| **Observability** | Prometheus `v2.55.1`, Grafana `11.4.0`, Node Exporter, cAdvisor | `5s` metric scraping, latency & downtime alert rules, provisioned 6-panel dashboard |

---

## 3. Repository Structure

```text
.
├── backend/                 # Express API, PostgreSQL init.sql, Prometheus metrics, Dockerfile
├── frontend/                # React + Vite SPA, Nginx reverse-proxy config, multi-stage Dockerfile
├── vm/                      # Lab 2 Vagrantfile, Ubuntu VM Compose stack, deploy script, public SSH key
├── terraform/               # Lab 3 declarative Docker provider IaC (versions, providers, variables, main, outputs)
├── k8s/                     # Lab 4 Kubernetes ConfigMaps, Deployments, NodePort & ClusterIP Services
├── helm/ssed-makeup/        # Lab 5 parameterized Helm chart (Deployment, Service, cross-NS alias)
├── monitoring/              # Lab 6 Prometheus, alert rules, Node Exporter, cAdvisor, Grafana provisioning
├── labs/lab1..lab6/         # Per-lab LAB_NOTES.md documentation, cluster config, and lifecycle scripts
├── screenshots/             # Live captured screenshots of TaskFlow UIs, Prometheus, and Grafana
├── docker-compose.yml       # Lab 1 root Compose stack on custom bridge network app-net
├── EXECUTION_REPORT.md      # Full execution log, tool versions, endpoints, and verification summary
├── LAB_MANUAL.md            # Original AI316B practical manual reference
├── verify.env               # Environment profile matching local ports, VM IP, K8s & Grafana settings
└── verify.sh                # Automated 38-test verification framework
```

---

## 4. Lab Implementations

### Lab 1 Multi-Container Networking and Reverse Proxy
- **Key Files:** [docker-compose.yml](docker-compose.yml), [frontend/Dockerfile](frontend/Dockerfile), [backend/Dockerfile](backend/Dockerfile), [frontend/nginx.conf](frontend/nginx.conf)
- **Implementation:** Built pinned `node:22-alpine` and `nginx:1.27-alpine` images, attached all services to user-defined bridge network `app-net`, kept `backend` (`3000`), `postgres` (`5432`), and `redis` (`6379`) strictly internal, and configured Nginx with `Host`, `X-Real-IP`, `X-Forwarded-For`, and `X-Forwarded-Proto`.
- **Notes:** [Lab 1 Notes](labs/lab1/LAB_NOTES.md)

### Lab 2 Container Registry and Ubuntu VM Deployment
- **Key Files:** [vm/Vagrantfile](vm/Vagrantfile), [vm/docker-compose.vm.yml](vm/docker-compose.vm.yml), [vm/deploy-vm.sh](vm/deploy-vm.sh)
- **Implementation:** Launched `registry:2` on `localhost:5000`, pushed `ssed-frontend:1.0.0` and `ssed-backend:1.0.0`, provisioned Ubuntu 24.04 VM (`192.168.56.50`) via VirtualBox & Vagrant, configured `ufw` to permit only `OpenSSH` (`22/tcp`) and `80/tcp`, and verified external accessibility and port isolation.
- **Notes:** [Lab 2 Notes](labs/lab2/LAB_NOTES.md)

### Lab 3 Infrastructure as Code with Terraform
- **Key Files:** [terraform/versions.tf](terraform/versions.tf), [terraform/providers.tf](terraform/providers.tf), [terraform/variables.tf](terraform/variables.tf), [terraform/main.tf](terraform/main.tf), [terraform/outputs.tf](terraform/outputs.tf)
- **Implementation:** Provisioned `ssed-lab3-net`, `ssed-lab3-pgdata`, random runtime credentials, and labeled TaskFlow containers (`http://localhost:8088`), verified zero-drift idempotency (`terraform plan -detailed-exitcode` returning `0`), and applied an incremental label update.
- **Notes:** [Lab 3 Notes](labs/lab3/LAB_NOTES.md)

### Lab 4 Kubernetes Orchestration and Self-Healing
- **Key Files:** [k8s/](k8s/), [labs/lab4/kind-config.yaml](labs/lab4/kind-config.yaml), [labs/lab4/setup-k8s.sh](labs/lab4/setup-k8s.sh)
- **Implementation:** Created Kind cluster `ssed-lab`, loaded local SemVer images, deployed PostgreSQL, Redis, internal `ssed-backend-svc` (`ClusterIP`), and 3-replica `ssed-frontend` behind `ssed-frontend-svc` (`NodePort 30080`), and verified automatic Pod recreation during deletion chaos tests.
- **Notes:** [Lab 4 Notes](labs/lab4/LAB_NOTES.md)

### Lab 5 Helm Chart Packaging and Release Lifecycle
- **Key Files:** [helm/ssed-makeup/](helm/ssed-makeup/), [labs/lab5/test-helm-lifecycle.sh](labs/lab5/test-helm-lifecycle.sh)
- **Implementation:** Authored a strict-linted Helm chart parameterizing `image.tag`, `replicaCount`, and `service.port`, built `ssed-frontend:2.0.0`, and executed `install` (Revision 1) → `upgrade` (Revision 2) → `rollback 1` (monotonic Revision 3) → clean `uninstall`.
- **Notes:** [Lab 5 Notes](labs/lab5/LAB_NOTES.md)

### Lab 6 Observability with Prometheus and Grafana
- **Key Files:** [monitoring/docker-compose.yml](monitoring/docker-compose.yml), [monitoring/prometheus.yml](monitoring/prometheus.yml), [monitoring/alerts.yml](monitoring/alerts.yml), [monitoring/grafana/dashboards/taskflow-observability.json](monitoring/grafana/dashboards/taskflow-observability.json)
- **Implementation:** Deployed Prometheus (`9090`), Grafana (`3001:3000`), Node Exporter (`9100`), and cAdvisor (`8085`), configured 3 alert rules (`TaskFlowHighLatency`, `TaskFlowBackendDown`, `TaskFlowHigh5xxErrorRate`), provisioned a 6-panel dashboard, and validated live `FIRING` alert transition during a simulated backend outage.
- **Notes:** [Lab 6 Notes](labs/lab6/LAB_NOTES.md)

---

## 5. Automated Verification Results

Full verification run via `./verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml`:

| Suite | Description | Tests Passed | Score |
| :--- | :--- | :---: | :---: |
| **Lab 1** | Docker Compose, Bridge Network & Nginx Reverse Proxy | `9 / 9` | `18 / 18` |
| **Lab 2** | Local Registry (`localhost:5000`) & Ubuntu VM + UFW | `5 / 5` | `12 / 12` |
| **Lab 3** | Terraform HCL, Secret Audit, Idempotency & State | `6 / 6` | `15 / 15` |
| **Lab 4** | Kubernetes Manifests, NodePort & Pod Self-Healing | `7 / 7` | `20 / 20` |
| **Lab 5** | Helm Chart Strict Lint, Templating & Ephemeral Lifecycle | `6 / 6` | `18 / 18` |
| **Lab 6** | Prometheus Targets, PromQL, Alert Rules & Grafana Dashboard | `5 / 5` | `17 / 17` |
| **Total** | **All Six Suites** | **`38 / 38`** | **`100 / 100 (100%)`** |

---

## 6. Live Screenshots

### TaskFlow Across Environments (Compose, VM, Terraform, Kubernetes)

| Lab 1 Docker Compose (`127.0.0.1:80`) | Lab 2 Ubuntu VM (`192.168.56.50:80`) |
| :---: | :---: |
| ![Lab 1 TaskFlow UI](screenshots/lab1-taskflow-ui.png) | ![Lab 2 VM TaskFlow UI](screenshots/lab2-vm-taskflow-ui.png) |

| Lab 3 Terraform IaC (`127.0.0.1:8088`) | Lab 4 Kind Kubernetes (`127.0.0.1:30080`) |
| :---: | :---: |
| ![Lab 3 Terraform UI](screenshots/lab3-terraform-taskflow-ui.png) | ![Lab 4 K8s UI](screenshots/lab4-k8s-taskflow-ui.png) |

### Lab 6 Observability, Firing Alert Simulation and Dashboards

| Prometheus Targets (`4/4 UP`) | Prometheus Alert Firing (`TaskFlowBackendDown`) |
| :---: | :---: |
| ![Prometheus Targets](screenshots/lab6-prometheus-targets.png) | ![Prometheus Alert Firing](screenshots/lab6-prometheus-alerts-firing.png) |

| Grafana Observability Dashboard (Top Panels) | Grafana Outage Recovery & Resource Panels |
| :---: | :---: |
| ![Grafana Dashboard Top](screenshots/lab6-grafana-dashboard.png) | ![Grafana Dashboard Bottom](screenshots/lab6-grafana-panels-bottom.png) |

---

## 7. Endpoints and Port Allocation

| Component | URL | Host Port | Access |
| :--- | :--- | :--- | :--- |
| **TaskFlow Nginx Proxy (Lab 1)** | `http://127.0.0.1` | `80` | External |
| **TaskFlow Backend / DB / Redis (Lab 1)** | Internal `backend:3000` | — | Internal bridge `app-net` only |
| **Local OCI Registry (Lab 2)** | `http://localhost:5000` | `5000` | Host & VM (`192.168.56.1:5000`) |
| **Ubuntu VM TaskFlow (Lab 2)** | `http://192.168.56.50` | `80` (VM) | VirtualBox Host-Only (`ufw` allows `22`, `80`) |
| **Terraform TaskFlow (Lab 3)** | `http://localhost:8088` | `8088` | External |
| **Kubernetes NodePort (Lab 4)** | `http://127.0.0.1:30080` | `30080` | External (`ssed-frontend-svc`) |
| **Prometheus UI & API (Lab 6)** | `http://127.0.0.1:9090` | `9090` | External |
| **Grafana Dashboard (Lab 6)** | `http://127.0.0.1:3001` | `3001` | External (`3001:3000`; `admin`/`admin`) |
| **cAdvisor & Node Exporter (Lab 6)** | `http://127.0.0.1:8085`, `http://127.0.0.1:9100` | `8085`, `9100` | Scraped by Prometheus |

---

## 8. Quick Start Guide

```bash
# 1. Prepare runtime secrets (never commit .env)
cp .env.example .env

# 2. Start Lab 1 application stack
docker compose up -d --build

# 3. Start Lab 2 local registry and deploy to Ubuntu VM
docker run -d -p 5000:5000 --restart unless-stopped --name local-registry registry:2
docker build -t localhost:5000/ssed-backend:1.0.0 ./backend && docker push localhost:5000/ssed-backend:1.0.0
docker build -t localhost:5000/ssed-frontend:1.0.0 ./frontend && docker push localhost:5000/ssed-frontend:1.0.0
(cd vm && vagrant up) && ./vm/deploy-vm.sh

# 4. Provision Lab 3 Terraform infrastructure
terraform -chdir=./terraform init && terraform -chdir=./terraform apply -auto-approve

# 5. Deploy Lab 4 Kubernetes manifests to Kind
./labs/lab4/setup-k8s.sh

# 6. Test Lab 5 Helm release lifecycle
./labs/lab5/test-helm-lifecycle.sh

# 7. Start Lab 6 Prometheus & Grafana stack
docker compose -f ./monitoring/docker-compose.yml up -d

# 8. Run complete automated verification
./verify.sh -c verify.env --suite all --allow-destructive --strict -v
```

---

## 9. Documentation and Reports

- [Full Execution Report](EXECUTION_REPORT.md)
- [Original Lab Manual Reference](LAB_MANUAL.md)
- [Lab 1 Notes](labs/lab1/LAB_NOTES.md) · [Lab 2 Notes](labs/lab2/LAB_NOTES.md) · [Lab 3 Notes](labs/lab3/LAB_NOTES.md) · [Lab 4 Notes](labs/lab4/LAB_NOTES.md) · [Lab 5 Notes](labs/lab5/LAB_NOTES.md) · [Lab 6 Notes](labs/lab6/LAB_NOTES.md)
