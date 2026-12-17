#!/usr/bin/env bash
# Run in Git Bash after multipass launch 24.04 -n ssed-practice
set -euo pipefail
export MSYS_NO_PATHCONV=1
vm=ssed-practice
ip=$(multipass info "$vm" --format json | jq -br '.info["ssed-practice"].ipv4[0]')
test -n "$ip" && test "$ip" != null
key="$HOME/.ssh/ssed-practice"
mkdir -p "$HOME/.ssh"
if [[ ! -f "$key" ]]; then ssh-keygen -q -t ed25519 -N "" -f "$key"; fi
multipass transfer "$(cygpath -w "$key.pub")" "${vm}:practice.pub"
multipass exec "$vm" -- sh -c 'grep -qxFf practice.pub ~/.ssh/authorized_keys || cat practice.pub >> ~/.ssh/authorized_keys'
multipass exec "$vm" -- sudo bash -ec '
ufw default deny incoming
ufw allow OpenSSH
ufw allow 80/tcp
ufw --force enable
ufw status
apt-get -o Acquire::ForceIPv4=true update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y docker.io docker-compose-v2
usermod -aG docker ubuntu
systemctl enable --now docker
'
# A reverse tunnel lets the VM use the registry without an extra inbound port.
ssh_opts=(-o StrictHostKeyChecking=accept-new -i "$key")
ssh "${ssh_opts[@]}" ubuntu@"$ip" 'mkdir -p taskflow/backend/db'
scp "${ssh_opts[@]}" docker-compose.yml .env ubuntu@"$ip":taskflow/
scp "${ssh_opts[@]}" backend/db/init.sql ubuntu@"$ip":taskflow/backend/db/
ssh "${ssh_opts[@]}" -o ExitOnForwardFailure=yes -R 127.0.0.1:5000:127.0.0.1:5000 ubuntu@"$ip" '
set -e
cd taskflow
docker compose pull frontend backend
docker compose up -d --no-build
docker ps --format "table {{.Image}}\t{{.Status}}\t{{.Ports}}"
sudo ufw status
'
sed -i -e "s/^VM_PUBLIC_IP=.*/VM_PUBLIC_IP=\"$ip\"/" -e 's|^VM_SSH_KEY=.*|VM_SSH_KEY="$HOME/.ssh/ssed-practice"|' verify.env
curl --retry 12 --retry-all-errors --retry-delay 3 -fsS "http://$ip/health"
echo