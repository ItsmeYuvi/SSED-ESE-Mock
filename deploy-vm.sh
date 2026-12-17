#!/usr/bin/env bash
set -euo pipefail
# Reverse SSH forwarding makes the host registry accessible on VM loopback.
vagrant up --provider virtualbox
vagrant upload .env /home/vagrant/.env
vagrant upload backend/db/init.sql /home/vagrant/init.sql
sed -e 's/127.0.0.1:80:80/80:80/' -e 's|./backend/db/init.sql|./init.sql|' -e '/build:/d' docker-compose.yml |
  vagrant ssh -c 'cat > docker-compose.yml'
vagrant ssh -c 'docker compose pull && docker compose up -d && docker compose ps && sudo ufw status' -- -R 5000:127.0.0.1:5000 -o ExitOnForwardFailure=yes
