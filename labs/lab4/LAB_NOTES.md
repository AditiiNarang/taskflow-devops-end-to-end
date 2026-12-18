# Lab 4: Container Orchestration with Kubernetes (Kind, Deployment & Service)

## 1. Objective
Deploy the containerized TaskFlow stack onto a local Kubernetes cluster (`kind` cluster `ssed-lab`), scale the stateless frontend tier to 3 replicas, expose it via a `NodePort` Service (`30080`), keep backend/database/cache services internal (`ClusterIP`), verify HTTP accessibility, and prove Pod self-healing via controlled deletion.

## 2. Architecture and Workflow
- **Local Cluster ([labs/lab4/kind-config.yaml](./kind-config.yaml))**: Single-node Kind cluster (`kindest/node:v1.32.2`) mapping container `NodePort 30080` to `127.0.0.1:30080`.
- **Configuration & Secrets ([k8s/00-config.yaml](../../k8s/00-config.yaml))**: `taskflow-config` ConfigMap (`PORT`, `POSTGRES_DB`, `POSTGRES_USER`, `REDIS_URL`), `taskflow-init-sql` ConfigMap (`init.sql`), and runtime `taskflow-secrets` Secret created from `.env` outside YAML manifests.
- **Stateful & Internal Services ([k8s/01-postgres.yaml](../../k8s/01-postgres.yaml), [k8s/02-redis.yaml](../../k8s/02-redis.yaml), [k8s/03-backend.yaml](../../k8s/03-backend.yaml))**: `postgres`, `redis`, and `ssed-backend` exposed via internal `ClusterIP` Services (`postgres`, `redis`, `ssed-backend-svc`, and `backend` alias for Nginx upstream resolution).
- **Frontend Tier ([k8s/04-frontend.yaml](../../k8s/04-frontend.yaml))**: `ssed-frontend` Deployment (`replicas: 3`, `imagePullPolicy: IfNotPresent`, HTTP readiness/liveness probes) fronted by `ssed-frontend-svc` (`NodePort: 30080`).

## 3. Files Created or Modified
- [labs/lab4/kind-config.yaml](./kind-config.yaml) — Kind cluster definition with `extraPortMappings` for `30080`.
- [labs/lab4/setup-k8s.sh](./setup-k8s.sh) — Cluster bootstrap, `kind load` for `1.0.0` images, Secret creation, and rollout verification.
- [k8s/00-config.yaml](../../k8s/00-config.yaml)
- [k8s/01-postgres.yaml](../../k8s/01-postgres.yaml)
- [k8s/02-redis.yaml](../../k8s/02-redis.yaml)
- [k8s/03-backend.yaml](../../k8s/03-backend.yaml)
- [k8s/04-frontend.yaml](../../k8s/04-frontend.yaml)
- [verify.env](../../verify.env) — Configured `K8S_SERVICE_URL="http://127.0.0.1:30080"`.

## 4. Commands Executed
```bash
./labs/lab4/setup-k8s.sh
kubectl get pods,svc,endpoints -o wide
./verify.sh -c verify.env --suite lab4 --allow-destructive --strict -v
```

## 5. Important Configurations
- **`imagePullPolicy: IfNotPresent`**: Required for locally loaded `localhost:5000/ssed-*:1.0.0` images inside Kind without pulling from inside the node.
- **Dual Backend `ClusterIP` Services**: `ssed-backend-svc` satisfies verification (`TC4.5`), while `backend` matches the upstream hostname in [frontend/nginx.conf](../../frontend/nginx.conf) (`http://backend:3000`).
- **NodePort Mapping**: `ssed-frontend-svc` maps port `80` → `targetPort: 80` → `nodePort: 30080`, exposed on host `127.0.0.1:30080`.

## 6. Verification Results
- **Live Functional Check**: `http://127.0.0.1:30080/health` returned `{"status":"ok","postgres":"ok","redis":"ok"}`; full auth + PostgreSQL (`source=postgres`) + Redis (`source=redis-cache`) flow succeeded.
- **Self-Healing Chaos Check (`TC4.6`)**: Deleting `ssed-frontend-f6bc7958d-ddk6x` triggered ReplicaSet recreation; Deployment recovered 3/3 ready replicas in `9s` with a new Pod UID.
- **Automated Verification (`./verify.sh -c verify.env --suite lab4 --allow-destructive --strict -v`)**:
  - `TC4.1`–`TC4.7`: **7 Passed, 0 Failed, 0 Skipped — 20 / 20 points (100%)**.

## 7. Common Errors and Their Solutions
1. **`kind load docker-image` failing on multi-arch Docker Desktop images (`ctr: content digest ... not found`)**: Docker Desktop's containerd store can reference manifests for unpulled architectures in `docker save`. Loading single-arch custom images (`ssed-frontend:1.0.0`, `ssed-backend:1.0.0`) with `kind load` and letting Kind pull `postgres:16-alpine` / `redis:7-alpine` avoids the error.
2. **Nginx `502` or upstream resolution failure in Kubernetes**: Because `nginx.conf` proxies to `http://backend:3000`, defining a `ClusterIP` Service literally named `backend` alongside `ssed-backend-svc` ensures cluster DNS resolves `backend` without altering the container image.
3. **Non-K8s YAML in `./k8s`**: Placing `kind-config.yaml` under `labs/lab4/` instead of `./k8s/` prevents `kubectl apply --dry-run=server -f ./k8s` (`TC4.2`) from failing on the `kind.x-k8s.io/Cluster` kind.

## 8. Viva Questions with Concise Answers
1. **Explain the exact purpose of each manifest field:**
   - `apiVersion`: Kubernetes API group/version for the resource schema (e.g., `apps/v1`, `v1`).
   - `kind`: Resource type being declared (`Deployment`, `Service`, `ConfigMap`).
   - `metadata`: Identifying fields (`name`, `labels`, `namespace`).
   - `spec`: Desired configuration/state of the resource.
   - `replicas`: Desired count of identical Pods maintained by the Deployment's ReplicaSet.
   - `selector`: Label query (`matchLabels` on Deployment or `selector` on Service) matching managed Pods.
   - `template`: Pod specification blueprint used by the Deployment to create Pods.
   - Service `type`: How the Service is exposed (`ClusterIP` internal-only, `NodePort` cluster-node port, `LoadBalancer` external LB).
   - Service `port`: Port exposed on the Service's ClusterIP.
   - Service `targetPort`: Container port on backend Pods receiving forwarded traffic.

## 9. Screenshots or Evidence Required for Submission
- Output of `kubectl get deployments,pods,svc,endpoints -o wide`.
- Output showing Pod deletion and immediate replacement Pod creation (`kubectl get pods -w`).
- Browser screenshot of TaskFlow at `http://localhost:30080`.
- Terminal output of `./verify.sh -c verify.env --suite lab4 --allow-destructive --strict -v` showing `20 / 20 points (100%)`.
