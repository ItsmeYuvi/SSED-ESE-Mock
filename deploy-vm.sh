#!/usr/bin/env bash
set -eo pipefail
source verify.env
remote="$VM_SSH_USER@$VM_PUBLIC_IP"
opts=(-i "$VM_SSH_KEY" -o StrictHostKeyChecking=accept-new)
# Only transfer deployment files. Use a fresh VM provisioned by vagrant up.
ssh "${opts[@]}" "$remote" 'umask 077; cat > .env' < .env
ssh "${opts[@]}" "$remote" 'cat > init.sql' < backend/db/init.sql
sed -e 's/127.0.0.1:80:80/80:80/' -e 's|./backend/db/init.sql|./init.sql|' -e '/build:/d' docker-compose.yml |
  ssh "${opts[@]}" "$remote" 'cat > docker-compose.yml'
# Avoid downloading multi-platform database images again.
docker save --platform linux/amd64 postgres:16-alpine redis:7-alpine |
  ssh "${opts[@]}" "$remote" 'docker load'
ssh "${opts[@]}" -R 5000:127.0.0.1:5000 -o ExitOnForwardFailure=yes "$remote" \
  'docker compose pull frontend backend && docker compose up -d && docker compose ps && sudo ufw status'
