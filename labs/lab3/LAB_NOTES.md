# Lab 3: Infrastructure Provisioning as Code (Terraform)

## 1. Objective
Provision and manage the TaskFlow multi-container infrastructure declaratively using Terraform (`kreuzwerker/docker` and `hashicorp/random`), validate HCL formatting and syntax, verify idempotency with zero drift, test an incremental configuration update, and preserve Terraform state safely outside Git.

## 2. Architecture and Workflow
- **Provider Configuration ([terraform/providers.tf](../../terraform/providers.tf), [terraform/versions.tf](../../terraform/versions.tf))**: Uses `kreuzwerker/docker` (`~> 3.0`) over `unix:///var/run/docker.sock` and `hashicorp/random` (`~> 3.6`) to generate ephemeral credentials (`postgres_password`, `jwt_secret`) stored only in local state.
- **Resources ([terraform/main.tf](../../terraform/main.tf))**:
  - `docker_network.taskflow_net` (`ssed-lab3-net`, `driver = "bridge"`)
  - `docker_volume.postgres_data` (`ssed-lab3-pgdata`)
  - `docker_image` (`postgres:16-alpine`, `redis:7-alpine`, `localhost:5000/ssed-backend:1.0.0`, `localhost:5000/ssed-frontend:1.0.0`) with `keep_locally = true`
  - `docker_container` for `ssed-lab3-postgres` (uploads `init.sql`), `ssed-lab3-redis`, `ssed-lab3-backend` (internal only, zero host ports), and `ssed-lab3-frontend` (port `8088:80`) with `labels` and network `aliases`.
- **Outputs ([terraform/outputs.tf](../../terraform/outputs.tf))**: Exports `app_url` (`http://localhost:8088`), `network_name`, and `container_names`.

## 3. Files Created or Modified
- [terraform/versions.tf](../../terraform/versions.tf)
- [terraform/providers.tf](../../terraform/providers.tf)
- [terraform/variables.tf](../../terraform/variables.tf)
- [terraform/main.tf](../../terraform/main.tf)
- [terraform/outputs.tf](../../terraform/outputs.tf)
- `.terraform/`, `terraform/terraform.tfstate`, and `terraform/.terraform.lock.hcl` remain local (state and `.terraform/` excluded by [.gitignore](../../.gitignore)).

## 4. Commands Executed
```bash
terraform -chdir=./terraform fmt -recursive
terraform -chdir=./terraform init
terraform -chdir=./terraform validate
terraform -chdir=./terraform plan
terraform -chdir=./terraform apply -auto-approve
terraform -chdir=./terraform state list
terraform -chdir=./terraform output
terraform -chdir=./terraform plan -detailed-exitcode   # Returns exit code 0 (zero drift)

# After updating env_label in variables.tf from "lab3-iac" to "lab3-iac-v2":
terraform -chdir=./terraform plan
terraform -chdir=./terraform apply -auto-approve
terraform -chdir=./terraform plan -detailed-exitcode   # Returns exit code 0 (zero drift)

./verify.sh -c verify.env --suite lab3 --strict -v
```

## 5. Important Configurations
- **Secret Hygiene**: `random_password` generates runtime database and JWT secrets inside Terraform state so zero hardcoded credentials appear in `.tf` files.
- **Port Isolation & Collision Avoidance**: Terraform-managed frontend binds host port `8088:80` to coexist cleanly alongside Lab 1 (`80`); backend, Postgres, and Redis publish no host ports.
- **State Preservation**: `TF_EXPECT_DESTROYED=false` in `verify.env` keeps the 12 Terraform-managed resources running with verified zero-drift state (no unauthorized destruction).

## 6. Verification Results
- **Provisioning & Idempotency**: `terraform apply` added 12 resources; `terraform plan -detailed-exitcode` returned exit code `0` both initially and after the `env_label` update (`5 added, 0 changed, 5 destroyed` during label replacement).
- **Live Functional Check**: `http://127.0.0.1:8088/health` returned `{"status":"ok","postgres":"ok","redis":"ok"}`.
- **Automated Verification (`./verify.sh -c verify.env --suite lab3 --strict -v`)**:
  - `TC3.1`–`TC3.6`: **6 Passed, 0 Failed, 0 Skipped — 15 / 15 points (100%)**.

## 7. Common Errors and Their Solutions
1. **Spurious diff / drift in `kreuzwerker/docker` `docker_container` `env` or bind-mounts**: Ordering `env` keys consistently and using `upload { content = file(...) }` for `init.sql` instead of Windows/WSL cross-filesystem `host_path` mounts keeps `terraform plan -detailed-exitcode` strictly idempotent (`exit 0`).
2. **Service DNS resolution across renamed containers**: Adding `aliases = ["postgres"]`, `["redis"]`, and `["backend"]` inside `networks_advanced` preserves TaskFlow DNS names without modifying application code.

## 8. Viva Questions with Concise Answers
1. **Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.**
   - Declarative HCL describes the desired end state rather than imperative step-by-step commands. **Providers** (like `kreuzwerker/docker`) translate HCL resources into target API calls, while the **state file** (`terraform.tfstate`) maps HCL resource addresses to real-world object IDs/attributes so Terraform can compute minimal diffs, track dependencies, and detect drift.
2. **What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?**
   - `init` downloads required providers/modules and initializes the backend; `plan` refreshes state and computes an execution diff without changing infrastructure; `apply` executes the planned create/update/destroy API actions and writes updated state; `destroy` tears down all resources tracked in the state file in reverse dependency order.

## 9. Screenshots or Evidence Required for Submission
- Output of `terraform validate`, `terraform apply`, `terraform state list`, and `terraform output`.
- Output of `terraform plan -detailed-exitcode` confirming `No changes`.
- `http://localhost:8088` UI/health output and `./verify.sh -c verify.env --suite lab3 --strict -v` showing `15 / 15 points (100%)`.
