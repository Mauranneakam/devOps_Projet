# DevOps Project — Workshop API

## Team

| Name |
| --- |
| AKAM AKAM Mauranne |
| Djumo Audrey |
| SILEDJIE Roland |
| WANKO Ramses |

## Project overview

This project packages a Spring Boot REST API for managing programmers. The API uses MySQL for data storage, Maven for builds and tests, and Docker for containerization. It exposes a health endpoint, Prometheus metrics, and structured JSON logs.

This section covers the application, local database setup, automated tests, Docker image, and initial CI workflow. The team can add the other project sections below.

## Prerequisites

- Java 21
- Docker Desktop running with Linux containers
- PowerShell for the commands in this guide

The repository includes the Maven Wrapper. Run the commands from the repository root.

## 1. Start MySQL locally

Run this block the first time you set up the project. PowerShell generates a password for the local `workshop` database user. MySQL receives it as `MYSQL_PASSWORD`, and the application uses the same value as `DB_PASSWORD`.

```powershell
$env:DB_PASSWORD = [guid]::NewGuid().ToString('N')
$env:MYSQL_PASSWORD = $env:DB_PASSWORD

docker run -d --name workshop-mysql `
    -p 127.0.0.1:3307:3306 `
    -e MYSQL_DATABASE=st2apr_workshop `
    -e MYSQL_USER=workshop `
    -e MYSQL_PASSWORD `
    -e MYSQL_RANDOM_ROOT_PASSWORD=yes `
    mysql:8.4
```

Check startup with the following command. Wait for the final `ready for connections` message on port `3306`. Keep any logs containing the generated MySQL root password out of screenshots and commits.

```powershell
docker logs --tail 10 workshop-mysql
```

Each teammate can run these commands on their own machine. The same setup works with a different generated password on each installation.

## 2. Run the API from source

The application normally validates the database schema on startup. For a fresh local database, run it once with the following command to let Hibernate create the `programmer` table.

```powershell
$env:DB_PASSWORD = docker exec workshop-mysql printenv MYSQL_PASSWORD
.\mvnw.cmd spring-boot:run "-Dspring-boot.run.arguments=--spring.jpa.hibernate.ddl-auto=update"
```

After `Started WorkshopApplication` appears, stop the application with `Ctrl+C`. For subsequent starts, use the normal schema validation setting.

```powershell
$env:DB_PASSWORD = docker exec workshop-mysql printenv MYSQL_PASSWORD
.\mvnw.cmd spring-boot:run
```

If the existing MySQL container is stopped, run `docker start workshop-mysql` first and wait for MySQL to be ready. Reuse its original password with the command above.

### Database configuration

| Variable | Local value |
| --- | --- |
| `DB_URL` | Defaults to `jdbc:mysql://127.0.0.1:3307/st2apr_workshop` |
| `DB_USER` | Defaults to `workshop` |
| `DB_PASSWORD` | Supplied at runtime from the local MySQL container |

From a second PowerShell terminal, verify the API.

```powershell
(Invoke-RestMethod 'http://localhost:8080/health').status

Invoke-WebRequest -UseBasicParsing 'http://localhost:8080/programmers' |
    Select-Object StatusCode, Content
```

The health endpoint should return `UP`. The list endpoint should return HTTP `200` and `[]` when the table is empty.

### CRUD endpoints

| Method | Path | Purpose |
| --- | --- | --- |
| `GET` | `/programmers` | List programmers |
| `GET` | `/programmers/{id}` | Retrieve a programmer by ID |
| `POST` | `/programmers` | Create a programmer |
| `PUT` | `/programmers/{id}` | Update a programmer |
| `DELETE` | `/programmers/del/{id}` | Delete a programmer |

During local verification, a POST created an Ada Lovelace test record and returned HTTP `201`. A PUT changed her expertise language from Java to Python, and a subsequent GET returned the updated value. After the DELETE, the list endpoint returned HTTP `200` with an empty list.

## 3. Run the automated tests

```powershell
.\mvnw.cmd test
```

- `ProgrammerServiceTest` uses Mockito to verify that an existing programmer is updated and that an unknown ID produces an empty result without saving.
- `WorkshopApplicationTests` checks that the Spring application context starts with an in-memory H2 database.

The local Maven run completed with **3 tests passed, 0 failures, and 0 errors**. The test suite can run without starting the local MySQL container.

## 4. Check health, metrics, and logs

| Signal | Where to check |
| --- | --- |
| Health | `GET /health` |
| Prometheus metrics | `GET /prometheus` |
| Structured logs | Application console or `docker logs workshop-api` |

Spring Boot writes JSON logs in Logstash format to standard output. The logs include `@timestamp`, `level`, and `message`.

To see examples of HTTP and JVM metrics, send a request to the API first.

```powershell
Invoke-RestMethod 'http://localhost:8080/programmers' | Out-Null

curl.exe --fail --silent --show-error http://localhost:8080/prometheus |
    Select-String '^(http_server_requests_seconds_count|jvm_memory_used_bytes)\{' |
    Select-Object -First 10
```

## 5. Build and run the Docker image

Build the executable JAR and then build the image.

```powershell
.\mvnw.cmd clean package
docker build --tag workshop-api:local .
docker run --rm --entrypoint id workshop-api:local
```

The image uses a Java 21 JRE base pinned by digest and runs as UID and GID `10001`. The Docker build copies the packaged JAR into the image. Database credentials are supplied when the container starts.

For the first containerized run, create a Docker network and connect the existing MySQL container to it. Complete the local schema initialization in section 2 before running the API container.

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

Inside the Docker network, the API connects to MySQL at `workshop-mysql:3306`. From the host, use port `8081` to reach the containerized API.

```powershell
docker logs --tail 25 workshop-api

(Invoke-RestMethod 'http://localhost:8081/health').status

Invoke-WebRequest -UseBasicParsing 'http://localhost:8081/programmers' |
    Select-Object StatusCode, Content
```

The local Docker smoke test returned `UP` for `/health` and HTTP `200` with `[]` for `/programmers`. The container logs confirmed a MySQL connection and showed the application startup message in JSON.

## 6. Continuous integration

The GitHub Actions workflow is defined in `.github/workflows/ci.yml`. It runs on pull requests and on pushes to `feature/audrey` and `main`. The `Build and test` job uses Java 21 and runs `bash ./mvnw --batch-mode verify` to build the application and execute its test suite.

The Maven build and tests have been verified locally. The first GitHub Actions run is pending verification.

### Remaining CI/CD work

- Add static analysis.
- Add dependency and container image scans, and block publication when a scan finds a critical vulnerability.
- Publish the Docker image with the Git commit SHA as its tag.
- Automate deployment to the team environment.

## Kubernetes and deployment

*To be completed by the team.*

## Infrastructure as code

*To be completed by the team.*

## Monitoring, log collection, and incident response

*To be completed by the team.*