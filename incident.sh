#!/usr/bin/env bash
set -eo pipefail
# Only interrupt this project's Compose backend.
trap 'docker compose start backend; docker compose exec -T frontend nginx -s reload; rm -f .incident.env' EXIT
sed 's/^REQUIRE_FIRING_ALERT=false/REQUIRE_FIRING_ALERT=true/' verify.env > .incident.env
node -e 'let end=Date.now()+15000;(async()=>{while(Date.now()<end){await (await fetch("http://127.0.0.1/health")).text();await new Promise(r=>setTimeout(r,50))}})()'
docker compose stop backend
sleep 22
curl -fsS http://127.0.0.1:9090/api/v1/alerts | jq '.data.alerts[] | [.labels.alertname,.state]'
bash verify.sh -c .incident.env --suite lab6 -v
