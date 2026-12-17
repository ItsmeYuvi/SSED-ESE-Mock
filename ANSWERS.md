# TaskFlow (AI316B) – Written Conceptual Answers

## Lab 1: Multi-Container Networking & Reverse Proxy

1. **Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?**
   - **Automatic DNS service discovery:** Containers on a user-defined bridge network can resolve each other by service/container name (e.g., `backend:3000`, `postgres:5432`, `redis:6379`), whereas the default `bridge` network only supports communication by IP address (unless legacy `--link` flags are used).
   - **Network isolation:** Only containers explicitly attached to the user-defined bridge can communicate with each other, isolating internal tiers (`backend`, `postgres`, `redis`) from unrelated containers on the host.
   - **Live attach/detach & custom configuration:** Containers can be connected to or disconnected from user-defined networks without recreating them, and you can configure custom subnets, gateways, and MTU settings.

2. **Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.**
   - **Reverse proxy role:** Nginx listens on the public entry point (`:80`), serves static React build assets from `/usr/share/nginx/html` for `/`, and intercepts `/api/` and `/health` requests, forwarding them over the internal Docker bridge network to `http://backend:3000`. The backend, database, and cache remain unexposed to the host.
   - **Purpose of forwarding headers:**
     - `Host $host`: Forwards the requested hostname. The Nginx $host variable can omit an explicit port.
     - `X-Real-IP $remote_addr`: Passes the client's actual IP address rather than Nginx's internal bridge IP.
     - `X-Forwarded-For $proxy_add_x_forwarded_for`: Appends the client IP to the proxy chain for auditing, rate-limiting, and logging.
     - `X-Forwarded-Proto $scheme`: Tells the backend whether the original client connection used `http` or `https`.

---

## Lab 2: Container Image Publishing & VM Deployment

**Outline the end-to-end steps required to move a locally built container image to a running state on a remote VM instance.**
1. **Build & Tag:** Build the application image locally and tag it with a versioned registry reference (e.g., `docker build -t localhost:5000/ssed-backend:1.0.0 ./backend`).
2. **Push to Registry:** Push the tagged image to an accessible container registry (`docker push localhost:5000/ssed-backend:1.0.0`).
3. **Prepare VM & Firewall:** Provision the VM, install Docker, configure `insecure-registries` if using a plain HTTP registry, and restrict inbound traffic with `ufw` to allow only SSH (`OpenSSH`) and web traffic (`80/tcp`), leaving internal ports (`3000`, `5432`, `6379`) unpublished.
4. **Pull & Run on VM:** On the VM, create the internal Docker network, pull the versioned images from the registry, start `postgres` and `redis` without host port mappings, and run the `backend` and `frontend` containers in detached mode (`-d`) with the required environment variables (`DATABASE_URL`, `REDIS_URL`, `JWT_SECRET`), publishing only port `80` on the frontend/proxy.
This deployment uses an SSH reverse tunnel to reach the host registry on VM loopback during the pull. No extra inbound registry rule is needed.
5. **Verify:** Confirm containers are healthy (`docker ps`) and test the endpoint from the host (`http://<VM_IP>`).

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

1. **Explain how Terraform supports declarative infrastructure provisioning and describe the roles of providers and the state file.**
   - **Declarative provisioning:** In HCL (`.tf` files), you declare *what* the desired end state of the infrastructure should be (networks, containers, ports, labels) rather than writing imperative step-by-step scripts. Terraform computes the dependency graph and execution plan to reach that state.
   - **Providers:** Plugins (e.g., `kreuzwerker/docker`) that translate Terraform resource blocks into API calls against a specific target platform (Docker Engine, AWS, VirtualBox, etc.).
   - **State file (`terraform.tfstate`):** Maps declared HCL resources to real-world resource IDs and attributes. Terraform uses it to detect drift, compute minimal diffs during `plan`, and know what to update or delete during `apply` and `destroy`.

2. **What happens during each of the four core Terraform lifecycle stages (`init`, `plan`, `apply`, `destroy`)?**
   - `terraform init`: Initializes the working directory, downloads and installs the required provider plugins, and sets up the state backend.
   - `terraform plan`: Refreshes state against real infrastructure, compares it with the `.tf` configuration, and outputs a dry-run diff showing what will be created, modified, or destroyed.
   - `terraform apply`: Executes the planned API calls in dependency order to converge real infrastructure to the declared configuration and updates `terraform.tfstate`.
   - `terraform destroy`: Reads `terraform.tfstate` and tears down all Terraform-managed resources in reverse dependency order.

---

## Lab 4: Container Orchestration with Kubernetes

**Explain the exact purpose of the following fields in your manifests:**
- `apiVersion`: Specifies the Kubernetes API group and version used to parse the object schema (e.g., `apps/v1` for Deployments, `v1` for Services).
- `kind`: Declares the resource type being defined (e.g., `Deployment`, `Service`).
- `metadata`: Holds identifying information about the object, such as `name`, `namespace`, and `labels`.
- `spec`: Defines the desired state and configuration of the resource.
- `replicas`: (In `Deployment.spec`) Sets the target number of identical Pod instances the ReplicaSet controller must maintain.
- `selector`: (In `Deployment.spec` and `Service.spec`) Label query used to match the Pods managed by the Deployment or targeted by the Service.
- `template`: (In `Deployment.spec`) The Pod specification blueprint (`metadata.labels` + `spec.containers`) used to create new Pods.
- Service `type`: Determines how the Service is exposed (`ClusterIP` for internal cluster-only access, `NodePort` to expose a port on every node, `LoadBalancer` to provision an external load balancer).
- `port`: The port on which the Kubernetes Service itself listens for incoming traffic.
- `targetPort`: The port inside the backend Pod's container to which the Service forwards traffic.

---

## Lab 5: Application Release Management with Helm Charts

**Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.**
- `helm install`: Renders the chart's Go templates using `values.yaml` (and any `--set` overrides), submits the resulting manifests to the Kubernetes API server, and stores the release metadata as **Revision 1**.
- `helm upgrade`: Re-renders templates with updated chart/values, applies the diff to existing Kubernetes resources, and increments the release revision (e.g., **Revision 2**).
- `helm rollback <release> <revision>`: Restores the Kubernetes manifests from a previous revision's snapshot. **Revision numbering is strictly monotonic**—rolling back from Revision 2 to Revision 1 does *not* overwrite or delete Revision 1 or 2; instead, it creates **Revision 3** whose state matches Revision 1.
- `helm uninstall`: Deletes all Kubernetes resources tracked by the release and removes the release history from the cluster.

---

## Lab 6: Observability, Alerting & Dashboards

1. **Differentiate between Prometheus and Grafana in a monitoring architecture, clearly stating the primary responsibility of each.**
   - **Prometheus:** A time-series metrics collection, storage, and alerting engine. Its primary responsibility is **scraping** `/metrics` endpoints on a schedule, storing time-series data, evaluating **PromQL** queries, and firing **alerting rules**.
   - **Grafana:** A visualization and dashboarding platform. Its primary responsibility is **querying** data sources (like Prometheus) and rendering **dashboards**, graphs, and visual panels for operators to inspect system health.

2. **Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures in production.**
   - **Metrics** (e.g., `http_requests_total`, `http_request_duration_seconds_bucket`) continuously record system behavior at high resolution.
   - **Alerts** evaluate PromQL thresholds against those metrics (e.g., p95 latency > 0.5s or 5xx error rate > 0.05/s) to automatically **detect** anomalies and enter a firing state. A notification service such as Alertmanager can then route the alert to engineers.
   - **Dashboards** correlate throughput, latency, error rates, and container CPU/memory utilization side-by-side so engineers can **diagnose** whether a slowdown is caused by traffic spikes, resource exhaustion, or failing downstream dependencies.
