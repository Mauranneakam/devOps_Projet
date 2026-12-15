# DevOps Project — Workshop API

## Team

| Name |
| --- |
| AKAM AKAM Mauranne |
| Djumo Audrey |
| SILEDJIE Roland |

## Project overview

This project packages a Spring Boot REST API for managing programmers. The API uses MySQL for data storage, Maven for builds and tests, and Docker for containerization. It exposes a health endpoint, Prometheus metrics, and structured JSON logs.

This section covers the application, local database setup, automated tests, Docker image, and initial CI workflow. The team can add the other project sections below.

## Prerequisites

- JDK 21
- Docker Desktop running with Linux containers
- Windows PowerShell for the local commands below

Run the commands from the repository root, where `pom.xml` and `mvnw.cmd`
are located. Check that the Maven Wrapper is using Java 21.

```powershell
.\mvnw.cmd -version
```

If Maven reports an older Java version, set `JAVA_HOME` to your installed
JDK 21 directory and update `PATH` in the same terminal. Replace the example
path with your actual JDK installation path.

```powershell
$env:JAVA_HOME = 'C:\path\to\jdk-21'
$env:Path = "$env:JAVA_HOME\bin;$env:Path"
.\mvnw.cmd -version
```

## 1. Start MySQL locally

Each developer can run a local MySQL instance. The container initializes
the `st2apr_workshop` database and creates the `workshop` user. PowerShell
generates the password locally.

### First installation

```powershell
$env:MYSQL_PASSWORD = [guid]::NewGuid().ToString('N')

docker run -d --name workshop-mysql `
    -p 127.0.0.1:3307:3306 `
    -e MYSQL_DATABASE=st2apr_workshop `
    -e MYSQL_USER=workshop `
    -e MYSQL_PASSWORD `
    -e MYSQL_RANDOM_ROOT_PASSWORD=yes `
    mysql:8.4
```

If the container already exists, run `docker start workshop-mysql` to
reuse it and its data.

Check that MySQL accepts connections with the application account. If it
is still starting, wait a few seconds and retry until the command prints `1`.

```powershell
'SELECT 1;' | docker exec -i workshop-mysql sh -c `
    'MYSQL_PWD=$MYSQL_PASSWORD mysql -h 127.0.0.1 -u workshop -D st2apr_workshop -N'
```

## 2. Run the API from source

In the PowerShell terminal that will run Spring Boot, set the database
connection variables. The password is read from the local MySQL container
and supplied to the API at startup.

```powershell
$env:DB_URL = 'jdbc:mysql://127.0.0.1:3307/st2apr_workshop'
$env:DB_USER = 'workshop'
$env:DB_PASSWORD = docker exec workshop-mysql printenv MYSQL_PASSWORD
```

If port `8080` is already in use, run `$env:SERVER_PORT = '8082'` in this
terminal before starting the API. Use the same port in the checks below.

### Initialize a fresh local database

Run the following command once on an empty local database. The temporary
Hibernate setting creates the `programmer` table.

```powershell
.\mvnw.cmd spring-boot:run "-Dspring-boot.run.arguments=--spring.jpa.hibernate.ddl-auto=update"
```

When `Started WorkshopApplication` appears, stop Spring Boot with `Ctrl+C`.
Then use the normal launch command below. If the table already exists,
start directly with this command. Spring Boot validates the existing schema
during normal startup.

```powershell
.\mvnw.cmd spring-boot:run
```

### Verify the API and MySQL integration

In a second PowerShell terminal, check the API's health, create a programmer,
then retrieve the same record using the ID returned by the POST request.

```powershell
$api = 'http://localhost:8080' # Use 8082 if configured above
(Invoke-RestMethod "$api/health").status

$body = @{
    firstName = 'Ada'
    lastName = 'Lovelace'
    expertiseLanguage = 'Python'
} | ConvertTo-Json

$response = Invoke-WebRequest -UseBasicParsing -Method Post `
    -Uri "$api/programmers" `
    -ContentType 'application/json' `
    -Body $body

$response.StatusCode
$created = $response.Content | ConvertFrom-Json
Invoke-RestMethod "$api/programmers/$($created.id)"
```

The expected results are `UP`, HTTP `201`, and the saved record with its ID.
Before adding the first record, `GET /programmers` returns an empty list (`[]`).

To inspect the table directly in MySQL, run the following command and look
for `programmer` in the output.

```powershell
'SHOW TABLES;' | docker exec -i workshop-mysql sh -c `
    'MYSQL_PWD=$MYSQL_PASSWORD mysql -h 127.0.0.1 -u workshop -D st2apr_workshop'
```

### Programmer API endpoints

| Method | Path | Purpose |
| --- | --- | --- |
| `GET` | `/programmers` | List all programmers |
| `GET` | `/programmers/{id}` | Retrieve a programmer by ID |
| `POST` | `/programmers` | Create a programmer |
| `PUT` | `/programmers/{id}` | Update a programmer |
| `DELETE` | `/programmers/del/{id}` | Delete a programmer |

During local verification, a POST created an Ada Lovelace test record and
returned HTTP `201`. A PUT changed her expertise language from Java to
Python. A subsequent GET returned the updated value. After the DELETE,
the list endpoint returned HTTP `200` with an empty list.

## 3. Run the automated tests

```powershell
.\mvnw.cmd test
```

- `ProgrammerServiceTest` uses Mockito to verify that an existing programmer
  is updated and that an unknown ID produces an empty result without saving.
- `WorkshopApplicationTests` checks that the Spring application context
  starts with an in-memory H2 database.

The local Maven run completed with **3 tests passed, 0 failures, and 0 errors**.
The test suite can run without starting the local MySQL container.

## 4. Check health, metrics, and logs

| Signal | Where to check |
| --- | --- |
| Health | `GET /health` |
| Prometheus metrics | `GET /prometheus` |
| Structured logs | Spring Boot console or `docker logs workshop-api` |

Spring Boot writes structured JSON logs in Logstash format to standard
output. The logs include `@timestamp`, `level`, and `message`.

To see examples of HTTP and JVM metrics, send a request to the API and
inspect the Prometheus endpoint.

```powershell
$api = 'http://localhost:8080' # Use 8082 if configured in section 2
Invoke-RestMethod "$api/programmers" | Out-Null

curl.exe --fail --silent --show-error "$api/prometheus" |
    Select-String '^(http_server_requests_seconds_count|jvm_memory_used_bytes)\{' |
    Select-Object -First 10
```

## 5. Build and run the Docker image — Audrey

Build the executable JAR, build the image, and check the container user.

```powershell
.\mvnw.cmd clean package
docker build --tag workshop-api:local .
docker run --rm --entrypoint id workshop-api:local
```

The image uses a Java 21 JRE base pinned by digest and runs as UID and GID
`10001`. The Docker build copies the packaged JAR into the image. Database
credentials are supplied at container startup.

Before starting the API container, complete the local schema initialization
in section 2. For the first containerized run, create a Docker network and
connect the existing MySQL container to it.

```powershell
docker network create workshop-net
docker network connect workshop-net workshop-mysql
```

Start the API container.

```powershell
$env:DB_PASSWORD = docker exec workshop-mysql printenv MYSQL_PASSWORD

docker run -d --name workshop-api `
    --network workshop-net `
    -p 127.0.0.1:8081:8080 `
    -e "DB_URL=jdbc:mysql://workshop-mysql:3306/st2apr_workshop" `
    -e "DB_USER=workshop" `
    -e DB_PASSWORD `
    workshop-api:local
```

Inside the Docker network, the API connects to MySQL at `workshop-mysql:3306`.
From the host, use port `8081` to reach the containerized API.

```powershell
docker logs --tail 25 workshop-api

(Invoke-RestMethod 'http://localhost:8081/health').status

Invoke-WebRequest -UseBasicParsing 'http://localhost:8081/programmers' |
    Select-Object StatusCode, Content
```

The local Docker smoke test returned `UP` for `/health` and HTTP `200`
for `/programmers`. The container logs confirmed a MySQL connection
and showed the application startup message in JSON.

## 6. Continuous integration and deployment

GitHub Actions runs `.github/workflows/ci.yml`. In the **Build and test**
job, Maven builds and tests the Java 21 application. SpotBugs analyzes
the compiled Java code, and Trivy scans both the packaged dependencies
and the Docker image. A failed test or a critical vulnerability blocks
image publication.

After the checks pass on a publishing run, the workflow pushes the scanned
image to GitHub Container Registry with the full Git commit SHA as its tag.

```text
ghcr.io/mauranneakam/devops_projet:<full-commit-sha>
```

To see these steps in the integrated project, open **Actions → CI → run #21**
on `main` (commit `3173414`). In **Build and test**, check the Maven build
and tests, the SpotBugs analysis, both Trivy scans, and **Publish scanned, 
image to GHCR**.

## Individual contributions

**Audrey.** I connected the Spring Boot API to MySQL and verified the CRUD
operations. I added automated tests, a health endpoint, Prometheus metrics,
and structured JSON logs. I packaged the application in a non-root Docker
image and configured the CI workflow to build, test, scan, and publish
the image to GHCR with the full commit SHA as its tag.

## 7. Kubernetes deployment (R4) *(Owner: Roland)*

Use a fresh single-node kind cluster with the default storage class. Section 8 covers provisioning. Install Docker, kind, kubectl, Bash, OpenSSL, curl and jq. On Windows, use Git Bash for the Bash blocks below and make sure `jq.exe` is on PATH. Use a clean checkout so the tag identifies the code being built.

### Deploy and check the API

For a cluster named `workshop-dev` and an existing namespace named `dev`, run these commands from the repository root. The local build needs Java 21. CI uses the scanned image instead.

```bash
kubectl config current-context  # expect kind-workshop-dev
image="workshop-api:$(git rev-parse HEAD)"
bash ./mvnw --batch-mode clean verify &&
  docker build -t "$image" . &&
  kind load docker-image "$image" --name workshop-dev &&
  bash k8s/deploy.sh dev "$image"
```

The deploy script generates the `workshop-db` Secret inside the namespace on first use and reuses it on subsequent rollouts. The API reads `DB_URL` and `DB_USER` from the ConfigMap and only `DB_PASSWORD` from the Secret. MySQL also receives a separate root password. Do not copy credentials into manifests, screenshots or logs.

- The MySQL Service resolves to `workshop-mysql:3306`. One MySQL pod uses a 1 GiB claim and the Recreate strategy to avoid concurrent writers. The entrypoint initializes the table on an empty volume. Readiness queries it with the application account before the API starts. Later schema changes require a migration.
- The API Service routes port 8080 to ready pods. Startup and liveness use `/health/liveness`. Readiness uses `/health`, including database availability. A database outage takes the API out of service without causing a restart loop.
- The Deployment keeps two replicas with CPU and memory requests and limits. RollingUpdate adds at most one extra pod and allows zero unavailable replicas. The script waits for both updated replicas, checks the exact image and verifies `/health` returns JSON with `status` equal to `UP` and `/programmers` returns an array.

To inspect the deployment, run the following commands. The final command holds the terminal open. Visit [health](http://127.0.0.1:18080/health) or [metrics](http://127.0.0.1:18080/prometheus) and press Ctrl+C to stop forwarding.

```bash
kubectl -n dev get pods,svc,pvc
kubectl -n dev get pods -L app.kubernetes.io/version
kubectl -n dev rollout history deployment/workshop-api
kubectl -n dev port-forward service/workshop-api 18080:8080
```

### Trace and roll back a release

Redeploy from another commit on the same cluster to create a second revision. Each revision records the image and full commit SHA in its change cause and pod template. The Deployment retains ten old ReplicaSets. After confirming the previous image is still available on the node, roll back and check the result.

```bash
kubectl -n dev rollout undo deployment/workshop-api
kubectl -n dev rollout status deployment/workshop-api --timeout=5m
kubectl -n dev rollout history deployment/workshop-api
```

### Hybrid or multi-cloud deployment

Deploy the same SHA-tagged image to each cluster using a read-only registry identity. Supply a per-cluster ConfigMap for the database address and use each platform's secret manager to populate `workshop-db`. Replace the development MySQL pod with a managed database on a private, TLS-protected network. Keep one writable primary and test replica promotion before failover. Route traffic through regional ingress endpoints with health checks. Roll out to one region, verify health and error rates, then shift traffic and repeat in the next region. Use separate Terraform state per cluster to isolate changes.

## 8. Infrastructure as Code (R5)*(Owner: Roland)*

### Create a local environment

Start Docker Desktop in Linux container mode. Use Terraform 1.12.2, kind 0.31.0, a kubectl client compatible with Kubernetes 1.35 and the tools listed in section 7. The kind node image and Terraform provider versions are pinned. Run the Bash blocks from the repository root in one shell.

The first Terraform root, `infra/`, provisions the cluster and writes a dedicated kubeconfig. The second, `infra/namespace/`, uses that file to provision the namespace and ResourceQuota. This order lets the Kubernetes provider connect to a live API server during planning.

```bash
(
  set -e
  terraform -chdir=infra fmt -check -recursive
  for root in infra infra/namespace; do
    terraform -chdir="$root" init
    terraform -chdir="$root" validate
    terraform -chdir="$root" plan -out=dev.tfplan
    terraform -chdir="$root" apply dev.tfplan
  done
)
```

Check that both applies succeeded, then select the generated kubeconfig for this shell. Verify the namespace and quota before running the build and deploy commands in section 7.

```bash
export KUBECONFIG="$(terraform -chdir=infra output -raw kubeconfig_path)"
terraform -chdir=infra output cluster_name
terraform -chdir=infra/namespace output
kubectl -n dev get resourcequota
```

The defaults are `cluster_name=workshop-dev` and `namespace=dev`. To customize them, export `TF_VAR_cluster_name` and `TF_VAR_namespace` before planning, use those names in section 7 and retain the variables until teardown. Use one environment per checkout. CI includes the run ID and attempt in the cluster name.

### State and cleanup

Each Terraform root keeps local state in its own directory. Keep both states until destruction. They are private to the current checkout or isolated runner. Never commit or upload state, backups, plans, credentials or `.terraform/`. The cluster state can contain a client key. Store local files on an encrypted disk with user-only access. For shared infrastructure use an encrypted remote backend with access control, state locking and separate keys per environment and root.

Destroy the namespace first while its API server is reachable. These commands remove the database volume and all development data. Review each plan before confirming. CI performs both steps automatically, including after a failed rollout.

```bash
terraform -chdir=infra/namespace destroy &&
  terraform -chdir=infra destroy &&
  unset KUBECONFIG
```

## Monitoring, log collection, and incident response

## 9. Observability (R6)*(Owner: Mauranne)*


Metrics are collected by Prometheus and shown in a Grafana dashboard. Two symptom-based alerts watch the API. Logs are collected by Promtail and stored in Loki. The monitoring stack runs in the `monitoring` namespace and watches the API in `dev`.


| File | Purpose |
| --- | --- |
| `monitoring/servicemonitor.yaml` | ServiceMonitor scraping `/prometheus` every 15 s |
| `monitoring/prometheusrule.yaml` | Alert rules: `HighErrorRate`, `HighLatency` |
| `monitoring/dashboards/workshop.json` | Golden signals dashboard (Grafana export) |
| `docs/slo.md` | SLO definition and error budget |
| `docs/log-queries.md` | Example Loki queries |
| `docs/runbook.md` | Runbook for the failure scenarios |
| `docs/incident-timeline.md` | Timestamped timeline of the handled incident |
| `docs/postmortem.md` | Blameless postmortem with 5 Whys and follow-up actions |


### 9.1 Install


Requires the kind cluster and the API deployed in `dev` (section 7).


```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update


kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -
helm upgrade --install monitoring prometheus-community/kube-prometheus-stack -n monitoring --wait --timeout 10m
helm upgrade --install loki grafana/loki-stack -n monitoring \
  --set grafana.enabled=false \
  --set promtail.enabled=true \
  --set loki.persistence.enabled=false \
  --wait --timeout 5m


kubectl apply -f monitoring/servicemonitor.yaml
kubectl apply -f monitoring/prometheusrule.yaml
```


The Helm release name must be `monitoring`. The ServiceMonitor and PrometheusRule need the label `release: monitoring` to be picked up. `grafana.enabled=false` skips a second Grafana, since the one from kube-prometheus-stack is reused.


### 9.2 Open the interfaces


Run each command in its own terminal and keep it open:


```bash
kubectl -n monitoring port-forward svc/monitoring-kube-prometheus-prometheus 9090:9090
kubectl -n monitoring port-forward svc/monitoring-grafana 3001:80
kubectl -n dev port-forward service/workshop-api 18080:8080
```


- Prometheus: http://localhost:9090/targets (target `workshop-api` must be `UP`) and http://localhost:9090/alerts
- Grafana: http://localhost:3001, user `admin`. Get the password with:


```bash
kubectl -n monitoring get secret monitoring-grafana -o jsonpath="{.data.admin-password}" | base64 -d; echo
```


On Windows PowerShell, decode the password with:


```powershell
$secret = kubectl -n monitoring get secret monitoring-grafana -o jsonpath="{.data.admin-password}"
[System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($secret))
```


### 9.3 Metrics and SLO


The API exposes Micrometer metrics on `/prometheus`. The main series is `http_server_requests_seconds_count`, labelled with `uri`, `method` and `status`. Full details in [docs/slo.md](docs/slo.md).


- **SLI:** proportion of HTTP requests that do not return a 5xx status.
- **SLO:** 99.9 % of requests are non-5xx over a rolling 30-day window.
- **Error budget:** 0.1 %, about 43 minutes of failure per month.
- **Secondary latency objective:** p95 below 500 ms.


| Golden signal | PromQL |
| --- | --- |
| Traffic | `sum(rate(http_server_requests_seconds_count[5m]))` |
| Errors | `sum(rate(http_server_requests_seconds_count{status=~"5.."}[5m])) / sum(rate(http_server_requests_seconds_count[5m]))` |
| Latency (p95) | `histogram_quantile(0.95, sum by (le) (rate(http_server_requests_seconds_bucket[5m])))` |
| Saturation (JVM heap) | `sum by (pod) (jvm_memory_used_bytes{area="heap", namespace="dev"})` |
| Availability (30 days) | `1 - (sum(increase(http_server_requests_seconds_count{status=~"5.."}[30d])) / sum(increase(http_server_requests_seconds_count[30d])))` |


### 9.4 Alerts


| Alert | Condition | Severity | Meaning |
| --- | --- | --- | --- |
| `HighErrorRate` | 5xx ratio above 10 % for 2 minutes | critical | Users receive errors |
| `HighLatency` | p95 above 500 ms for 5 minutes | warning | Users wait too long |


Both alerts measure user-facing symptoms, not causes. `for:` filters short spikes, and `severity` sets urgency. Each alert points to `docs/runbook.md`.


### 9.5 Dashboard


`Workshop - Golden Signals` has four panels: traffic, errors, latency and saturation. The JSON file is an export from Grafana (**Dashboard settings > JSON Model**).


To import it: **Dashboards > New > Import**, upload `monitoring/dashboards/workshop.json`, and select the Prometheus data source.


### 9.6 Centralized logs (Loki)


Add Loki in Grafana: **Connections > Data sources > Add data source > Loki**, URL `http://loki:3100`, then **Save & test**.


Example LogQL queries (Grafana > Explore > Loki), more in [docs/log-queries.md](docs/log-queries.md):


| Query | Purpose |
| --- | --- |
| `{namespace="dev"}` | All application logs |
| `{namespace="dev"} \|= "ERROR"` | Lines containing `ERROR` |
| `{namespace="dev"} \| json \| level="ERROR"` | Errors filtered on the JSON field `level` |
| `sum by (level) (count_over_time({namespace="dev"} \| json [5m]))` | Log volume per level |


If the first query returns nothing, open a log line in Explore to check its labels and adjust the selector.

> Note: on this Loki version, the "Logs volume" panel in Explore may show a parse
> error — it is a Grafana display issue only. The logs and the queries above work
> normally (verified: 252 log lines from the dev namespace visible in Explore).

### 9.7 Test routes


> `GET /slow` (random latency up to 2 s) and `GET /boom` (HTTP 500 about 30 % of the time) are defined in `TestController`. They generate latency and errors to exercise the alerts and the incident. Remove them before any production use.

## 10. Incident and postmortem (R7) *(Owner: Mauranne)*


A real fault was injected and handled following the full lifecycle: **detect, mitigate, fix, verify, all-clear**. The incident (December 14, 2026): sustained traffic on `/boom` drove the 5xx error ratio to 27 %; the `HighErrorRate` alert fired; the responder stopped the fault source and the system recovered within one minute. Both alerts returned to inactive.


| Step | What was done | Evidence |
| --- | --- | --- |
| Detect | Alert `HighErrorRate` went to FIRING (error ratio 0.26) | Prometheus `/alerts` screenshot |
| Investigate | Cause identified: the `/boom` traffic loop | Prometheus graph, rollout history |
| Mitigate | Traffic loop stopped (`Ctrl+C`) | Error ratio drops to 0 |
| Verify | Error ratio back to 0, alert returns to inactive | Grafana panel, Prometheus `/alerts` screenshot |
| All-clear | Declared, both alerts inactive | `docs/incident-timeline.md` |


Documents:
- `docs/incident-timeline.md`: timestamped events, with the source of each observation.
- `docs/postmortem.md`: blameless analysis, timeline, root cause (5 Whys), actions with owner and deadline.
- `docs/runbook.md`: two failure scenarios, HighErrorRate after a release and API not ready because the database is down.

## 11. GenAI usage declaration *(Owner: Team)*

## GenAI usage *(By Mauranne)*
I used an AI assistant (Claude) during this project. It helped me structure the monitoring and incident documents, write parts of the README, and debug Kubernetes, Helm, Grafana and PowerShell commands. I checked each command by running it myself and verified the results: Prometheus targets, alert states, dashboard panels, Loki log queries and git history. The incident timestamps, metrics and screenshots come from my own test runs. I reviewed and edited every generated text before committing it.

### Audrey

I used ChatGPT to help troubleshoot the Java 21 and MySQL setup, draft and review test and CI/CD configuration, and improve the README and my demo script. I ran the Maven tests, verified that the API could save and retrieve records in MySQL, tested the Docker container locally, and checked the GitHub Actions results for the build, security scans, and image publication.
