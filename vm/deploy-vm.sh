#!/usr/bin/env bash
set -euo pipefail

KEY="${HOME}/.ssh/ssed_vm_ed25519"
VM_USER="ubuntu"
VM_IP="192.168.56.50"
VM="${VM_USER}@${VM_IP}"
SSH_OPTS=(-i "$KEY" -o StrictHostKeyChecking=no -o ConnectTimeout=10)

REG_HOST="192.168.56.1:5000"
curl -fsS --max-time 3 "http://192.168.56.1:5000/v2/" >/dev/null 2>&1 || true

ssh "${SSH_OPTS[@]}" "$VM" "mkdir -p ~/taskflow"
scp "${SSH_OPTS[@]}" ./vm/docker-compose.vm.yml "$VM:~/taskflow/docker-compose.yml"
scp "${SSH_OPTS[@]}" ./backend/db/init.sql "$VM:~/taskflow/init.sql"
scp "${SSH_OPTS[@]}" ./.env "$VM:~/taskflow/.env"
ssh "${SSH_OPTS[@]}" "$VM" "sed -i '/^REGISTRY_HOST=/d' ~/taskflow/.env && echo 'REGISTRY_HOST=${REG_HOST}' >> ~/taskflow/.env"
ssh "${SSH_OPTS[@]}" "$VM" "cd ~/taskflow && docker compose pull && docker compose up -d --wait && docker compose ps"
