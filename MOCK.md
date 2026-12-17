# TaskFlow • Exam rehearsal

## Open Git Bash in this folder

Run `source practice.sh` in each new Git Bash terminal. It adds the portable tools in ../bin, selects the isolated Kind cluster and handles Windows jq line endings. Check `kubectl config current-context` returns **kind-ssed**. Always pass **-c verify.env** or the grader silently uses its defaults.

For a timed 90-minute drill, spend 20 minutes on Compose, 12 on publishing and VM, 13 on Terraform, 15 on Kubernetes, 15 on Helm, 10 on monitoring and 5 on evidence. Start the VM and downloads early. These times are suggestions. Use the original README as your question paper. Try writing each file from memory before checking the solution. Compare against the starter with `git diff 9772947 -- docker-compose.yml frontend backend`. Keep credentials, state and private keys out of submissions.

**Read first** — package.json scripts, .env.example, backend/src/server.js, backend/src/app.js, backend/src/metrics.js, backend/db/init.sql, frontend/nginx.conf, verify.env and the run_tc lines in verify.sh. Adapt names, ports, build commands, health paths and metrics to tomorrow's application.

```text
Browser -> host 80 -> frontend Nginx :80 -> React files
                                        -> /api/* and /health -> backend:3003
                                                                  |-> postgres:5432
                                                                  |-> redis:6379
Grafana :3002 -> prometheus:9090 -> backend:3003/metrics, node-exporter:9100, cadvisor:8080
```

The starter uses API 3000 and Grafana 3000. An unrelated project publishes 3000 on this laptop, so TC1.7 would flag it. This solution uses API **3003 internally** and Grafana **3002 on the host**. Keep PORT, Dockerfile, proxy, manifests, Prometheus and verify.env consistent. On the exam machine use its defaults if free.

## 1 • Docker and Nginx | 18 points

In a clean clone copy .env.example to .env once. Set the same password in POSTGRES_PASSWORD and DATABASE_URL and generate a long JWT secret. Keep the existing .env here. PostgreSQL initializes schema and credentials only on an empty data directory.

Build from the two component folders. Copy package.json first to cache dependencies. No lockfile means npm install. Vite needs build dependencies, then Nginx needs only dist and nginx.conf. Read docker-compose.yml in startup order. Database and Redis health checks gate backend startup. Only the frontend publishes a port.

```bash
docker compose config -q
docker compose up -d --build
docker compose ps
docker compose exec -T frontend nginx -t
docker compose exec -T frontend nginx -s reload
curl -i http://127.0.0.1/health
node smoke.mjs
bash verify.sh -c verify.env --suite lab1 --strict -v
```

Capture ps, nginx -t and health. /api/ may return 404 because Express has no such handler. /api/tasks without a JWT should return 401. smoke.mjs creates a disposable account and task. It checks registration, login, creation, two reads and an edit. PostgreSQL serves the first read. Redis caches that user's list for 30 seconds. An edit invalidates it.

**Viva.** A user-defined bridge gives automatic service-name DNS and separates the stack from unrelated containers. Inside Nginx, localhost means Nginx itself. proxy_pass without a URI preserves the API path. Host preserves the requested host, X-Real-IP carries the direct client address, X-Forwarded-For records the proxy chain and X-Forwarded-Proto records the scheme. Trust forwarding headers only from trusted proxies.

## 2 • Registry and Ubuntu VM | 12 points

```bash
docker start ssed-registry || docker run -d --name ssed-registry -p 127.0.0.1:5000:5000 registry:2
docker compose push
curl http://127.0.0.1:5000/v2/_catalog
vagrant up --provider virtualbox
bash deploy-vm.sh
curl http://192.168.56.87/health
bash verify.sh -c verify.env --suite lab2 -v
```

**Viva.** Build, tag with registry/repository:version, push, provision Ubuntu with Docker, allow SSH and web, supply environment and SQL, pull, run detached and test from the host. The VM has its own loopback. deploy-vm.sh uses SSH reverse forwarding so VM port 5000 temporarily reaches the host registry. It transfers Redis and PostgreSQL by docker save/load and pulls both app images through the tunnel. The VM publishes only web port 80. Docker port publishing can bypass UFW. Check sudo ufw status and docker compose ps via vagrant ssh. Capture the registry tags and VM page.

## 3 • Terraform | 15 points

Read terraform/main.tf. Image data sources reuse local Docker images. Resource blocks manage one isolated network, three internal containers with DNS aliases and a frontend on 8082. An SQL upload initializes the fresh database.

```bash
terraform -chdir=terraform fmt -recursive
terraform -chdir=terraform init
terraform -chdir=terraform validate
terraform -chdir=terraform plan
terraform -chdir=terraform apply
terraform -chdir=terraform output
terraform -chdir=terraform state list
terraform -chdir=terraform plan -detailed-exitcode
echo $?
curl http://127.0.0.1:8082/health
bash verify.sh -c verify.env --suite lab3 --strict -v
```

Change the stage label value, plan again, inspect the replacement and apply. Capture the diff and zero drift. Exit 0 means no changes, 1 error, 2 changes. Run the full grader while live for drift points. After grading tear down only this disposable stack.

```bash
terraform -chdir=terraform destroy -no-color 2>&1 | tee terraform/destroy.log
```

Set TF_EXPECT_DESTROYED=true in verify.env after teardown. Destroyed mode skips the drift check. Reset to false when provisioning again. Keep plans and state private.

**Viva.** HCL describes desired state. The provider translates operations to Docker API calls. State maps resource addresses to real IDs. Init installs providers, plan compares desired and actual infrastructure, apply executes reviewed changes and destroy removes managed resources. The five managed resources and four image lookups explain nine state entries.

## 4 • Kubernetes | 20 points

On this machine the cluster already exists. On a clean machine create it once after sourcing practice.sh.

```bash
kind create cluster --name ssed --image kindest/node:v1.32.2 --kubeconfig "$KUBECONFIG"
```

The v2 build is needed before load.sh because it preloads both releases. The frontend Dockerfile adds RELEASE to the visible heading during the Vite build.

```bash
docker build --build-arg RELEASE=2.0.0 -t localhost:5000/ssed-frontend:2.0.0 frontend
docker push localhost:5000/ssed-frontend:2.0.0
bash load.sh
kubectl create secret generic taskflow-env --from-env-file=.env --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -f k8s
kubectl get deploy,pods,svc
kubectl rollout status deploy/ssed-frontend
kubectl get endpoints ssed-frontend-svc
kubectl delete pod "$(kubectl get pod -l app=frontend -o jsonpath='{.items[0].metadata.name}')"
kubectl get pods -w
# Ctrl+C after three frontend pods are Ready
kubectl port-forward svc/ssed-frontend-svc 8081:80
```

In a second terminal run `node smoke.mjs http://127.0.0.1:8081`. Stop the forward with Ctrl+C before grading. Capture old and new pod names and three endpoints. The Deployment manages a ReplicaSet that replaces the missing pod. Run `bash verify.sh -c verify.env --suite lab4 --allow-destructive -v` only against the practice cluster.

**Viva.** apiVersion selects the API schema, kind the resource type, metadata the name and labels, spec the desired state, replicas the pod count, selector the matching labels and template the blueprint for new pods. Service type controls exposure. port is the Service listener, targetPort the destination container port and nodePort the port on each node. ClusterIP keeps the API internal. The extra backend Service preserves Nginx DNS. PostgreSQL uses a ConfigMap copy of init.sql and ephemeral storage for this exercise. Replacing its pod loses data.

## 5 • Helm | 18 points

Compare k8s/taskflow.yaml with helm/ssed-makeup/templates/taskflow.yaml. Parameterize image.tag, replicaCount and service.port. Leave targetPort at 80. Omit the fixed NodePort to avoid collision with Lab 4. Use a dedicated namespace per release because resource names are fixed. The template keeps credentials across upgrades.

```bash
chart=helm/ssed-makeup
helm lint --strict "$chart"
helm template trial "$chart" --set replicaCount=4,image.tag=2.0.0,service.port=8088 | grep -E 'replicas:|image:| port:'
helm install ssed-release "$chart" -n rehearsal --create-namespace --wait
helm upgrade ssed-release "$chart" -n rehearsal --set image.tag=2.0.0 --wait
helm history ssed-release -n rehearsal
helm rollback ssed-release 1 -n rehearsal --wait
helm history ssed-release -n rehearsal
helm uninstall ssed-release -n rehearsal --wait
kubectl get deploy,svc,pods -n rehearsal
bash verify.sh -c verify.env --suite lab5 --allow-destructive -v
```

Pause before each change. Run `kubectl port-forward -n rehearsal svc/ssed-frontend-svc 8083:80` in another terminal, open http://127.0.0.1:8083 and capture the heading. Restart forwarding after each change. Simulate rejecting the v2 heading and restore v1.

**Viva.** Install records revision 1, upgrade creates 2, rollback reuses the earlier configuration in new revision 3, and uninstall removes the release resources. Terminating pods may briefly remain. The APP VERSION column is Chart.yaml metadata. Verify the live image and UI separately. See evidence/revision1.png through revision3.png.

## 6 • Monitoring | 17 points

```bash
docker compose -f docker-compose.yml -f monitor.yml up -d
docker compose -f docker-compose.yml -f monitor.yml exec -T prometheus promtool check rules /etc/prometheus/alerts.yml
curl -s http://127.0.0.1:9090/api/v1/targets | jq '.data.activeTargets[] | [.scrapeUrl,.health]'
bash incident.sh
curl http://127.0.0.1/health
```

For the promtool command in Git Bash prefix the command with `MSYS_NO_PATHCONV=1` if it rewrites the container path. Open http://127.0.0.1:3002/d/taskflow/taskflow-lab (local admin/admin) and http://127.0.0.1:9090/alerts. Keep the dashboard open during incident.sh. It generates health traffic, stops only the Compose API, grades with active alerts required and restarts it. Watch up fall to zero, wait past the 10-second rule and confirm recovery. The two exporters stay up. Docker Desktop exporters describe the Linux VM.

**Viva.** Prometheus scrapes time series, stores them and evaluates rules. Grafana queries Prometheus and plots trends. Read monitoring/dashboard.json for exact queries. rate turns a counter into events per second. histogram_quantile estimates p95 from bucket rates grouped by le. Compare throughput, latency, 5xx, CPU and availability to distinguish slow responses from an unreachable target. An outage can produce no HTTP errors because no requests reach the API. A rule becomes pending, then firing after its duration. External notifications would require an additional receiver such as Alertmanager.

## Final check and common failures

```bash
source practice.sh
kubectl config current-context
bash verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml
```

This deletes a practice frontend pod and creates a temporary Helm namespace. Read every FAIL and SKIP. Keep screenshots of commands and results. Commit the configuration for each lab separately.

| Symptom | First thing to check |
|---|---|
| Nginx 502 | docker compose logs backend and curl /health. Wait for dependencies and confirm service DNS and PORT. |
| Login fails after a password change | Existing database volume may retain old credentials. Restore the matching .env. |
| ImagePullBackOff | kubectl describe pod NAME. Cluster images are separate from Docker Desktop. load.sh imports linux/amd64 to avoid Kind's missing multi-platform digest error. |
| No Service endpoints | Compare selector with template labels, then check readiness. |
| Helm reports an ownership conflict | Use a new namespace for the chart. |
| Grafana blank | Check Prometheus targets, use prometheus:9090 inside Grafana and generate traffic across several scrapes. |

**After practice.** Stop the VM with `vagrant halt`. Run `docker compose -f docker-compose.yml -f monitor.yml down` and `docker stop ssed-registry` to stop the local stack. The database volume persists. To discard the disposable cluster and its data use `kind delete cluster --name ssed --kubeconfig "$KUBECONFIG"`. Use the Terraform teardown above only after capturing the live grade.
