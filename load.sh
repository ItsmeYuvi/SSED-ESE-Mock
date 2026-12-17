#!/usr/bin/env bash
set -eo pipefail
for image in localhost:5000/ssed-frontend:{1.0.0,2.0.0} localhost:5000/ssed-backend:1.0.0 postgres:16-alpine redis:7-alpine; do
  echo "Loading $image"
  docker save --platform linux/amd64 "$image" | docker exec -i ssed-control-plane ctr -n k8s.io images import --platform linux/amd64 -
done
