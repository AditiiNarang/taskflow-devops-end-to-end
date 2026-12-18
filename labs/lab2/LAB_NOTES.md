# Lab 2: Container Image Publishing & VM Deployment (Local Registry & Ubuntu VM)

## 1. Objective
Package TaskFlow frontend and backend images with explicit semantic version tags (`1.0.0`), publish them to a local OCI container registry (`localhost:5000`), provision an Ubuntu 24.04 VM via Vagrant + VirtualBox (`192.168.56.50`), enforce host firewall rules (`ufw`), pull the published images into the VM, and verify live HTTP access and port isolation.

## 2. Architecture and Workflow
- **Host OCI Registry (`local-registry`, `registry:2`)**: Runs on `localhost:5000` with `insecure-registries` enabled in Docker Desktop (`localhost:5000`, `host.docker.internal:5000`).
- **Image Publishing**: `localhost:5000/ssed-backend:1.0.0` and `localhost:5000/ssed-frontend:1.0.0` are built from `./backend` and `./frontend` and pushed to `localhost:5000`.
- **Ubuntu 24.04 VM (`ssed-taskflow-vm`)**: Provisioned using VirtualBox (`192.168.56.50` host-only + NAT) with `docker.io`, `docker-compose-v2`, `ufw`, and `/etc/docker/daemon.json` configured to allow `192.168.56.1:5000`.
- **VM Runtime Isolation**: Only `22/tcp` (OpenSSH) and `80/tcp` are allowed in `ufw`, and only `frontend` publishes `80:80`; `backend`, `postgres`, and `redis` stay internal on the VM's Docker bridge network.

## 3. Files Created or Modified
- [vm/Vagrantfile](../../vm/Vagrantfile) — VirtualBox VM provisioning (`bento/ubuntu-24.04`, 2 vCPUs, 2 GB RAM, `192.168.56.50`), SSH key authorization, Docker + `ufw` setup.
- [vm/docker-compose.vm.yml](../../vm/docker-compose.vm.yml) — Compose definition deployed to `~/taskflow/docker-compose.yml` on the VM pulling `ssed-frontend:1.0.0` and `ssed-backend:1.0.0` from `192.168.56.1:5000`.
- [vm/deploy-vm.sh](../../vm/deploy-vm.sh) — Copies Compose manifest, DB schema, and `.env` securely over SSH/SCP and deploys the VM stack.
- [vm/ssed_vm_ed25519.pub](../../vm/ssed_vm_ed25519.pub) — Public SSH key injected for user `ubuntu` (private key stays outside repo at `/home/ubuntu/.ssh/ssed_vm_ed25519`).
- [verify.env](../../verify.env) — Updated `VM_PUBLIC_IP="192.168.56.50"` and `VM_SSH_KEY="/home/ubuntu/.ssh/ssed_vm_ed25519"`.
- [.gitignore](../../.gitignore) — Added `.vagrant/` and `vm/.env.vm`.

## 4. Commands Executed
```bash
# Start local registry and build/push SemVer 1.0.0 images
docker run -d -p 5000:5000 --restart unless-stopped --name local-registry registry:2
docker build -t localhost:5000/ssed-backend:1.0.0 ./backend
docker build -t localhost:5000/ssed-frontend:1.0.0 ./frontend
docker push localhost:5000/ssed-backend:1.0.0
docker push localhost:5000/ssed-frontend:1.0.0

# Provision VirtualBox Ubuntu VM (from Windows PowerShell in ./vm)
vagrant up

# Deploy registry-backed stack onto VM and verify Lab 2
./vm/deploy-vm.sh
./verify.sh -c verify.env --suite lab2 --strict -v
```

## 5. Important Configurations
- **Host Docker Daemon (`%USERPROFILE%\.docker\daemon.json`)**: `"insecure-registries": ["localhost:5000", "host.docker.internal:5000"]`.
- **VM Docker Daemon (`/etc/docker/daemon.json`)**: `"insecure-registries": ["192.168.56.1:5000", "10.0.2.2:5000", "localhost:5000"]`.
- **VM Firewall (`ufw`)**: Default deny incoming; allowed `OpenSSH` (`22/tcp`) and `80/tcp` only.

## 6. Verification Results
- **Registry Check**: `http://localhost:5000/v2/_catalog` returned `{"repositories":["ssed-backend","ssed-frontend"]}`.
- **VM Live E2E Check**: `http://192.168.56.50/health` returned `{"status":"ok","postgres":"ok","redis":"ok"}`; user registration, task creation, PostgreSQL read (`source=postgres`), and Redis cache read (`source=redis-cache`) succeeded.
- **Automated Verification (`./verify.sh -c verify.env --suite lab2 --strict -v`)**:
  - `TC2.1`–`TC2.5`: **5 Passed, 0 Failed, 0 Skipped — 12 / 12 points (100%)**.

## 7. Common Errors and Their Solutions
1. **WSL Docker credential helper error (`exec format error` on `docker-credential-desktop.exe`)**: WSL2 without `WSLInterop` binfmt failed invoking `.exe` helpers. Setting `/home/ubuntu/.docker/config.json` to `{}` inside WSL2 resolved `docker run`/`push` cleanly.
2. **Pulling from `localhost:5000` inside the VM**: Inside the VM, `localhost` refers to the VM itself. Using the VirtualBox host-only gateway IP (`192.168.56.1:5000`) in the VM's `insecure-registries` lets the VM pull directly from the host registry.
3. **Vagrant synced folder errors on cloud boxes**: Disabling `/vagrant` synced folders (`disabled: true`) avoids VirtualBox Guest Additions kernel module build issues while transferring files via `provision "file"` and `scp`.

## 8. Viva Questions with Concise Answers
1. **Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.**
   - (1) Build and tag the image with an explicit semantic version pointing to the registry (`docker build -t <registry>/<repo>:<tag>`), (2) authenticate/configure registry trust on both builder and target VM, (3) push the image layers and OCI manifest (`docker push`), (4) provision and harden the target VM with Docker and firewall rules allowing only SSH and web traffic, (5) pull the versioned image on the VM (`docker pull` / `docker compose pull`) with runtime environment config, and (6) start containers detached and verify `/health` and port isolation.

## 9. Screenshots or Evidence Required for Submission
- `curl http://localhost:5000/v2/_catalog` and `docker push` output for `1.0.0` images.
- `ssh ubuntu@192.168.56.50 "sudo ufw status verbose && docker ps"` showing `ufw` active (`22/tcp`, `80/tcp`) and published images running.
- Browser screenshot accessing TaskFlow at `http://192.168.56.50`.
- Terminal output of `./verify.sh -c verify.env --suite lab2 --strict -v` showing `12 / 12 points (100%)`.
