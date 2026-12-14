# Runbook — Workshop API

## Scenario 1: HighErrorRate after a release

**Alert:** `HighErrorRate` (critical) — 5xx ratio above 10 % for 2 minutes.

### Symptoms
- Prometheus http://localhost:9090/alerts shows `HighErrorRate` in FIRING
- The error-ratio panel rises on the Grafana dashboard
- Users receive HTTP 500 responses

### Quick checks
1. Check which revision is deployed and when it changed:

       kubectl -n dev rollout history deployment/workshop-api

2. Check recent application logs:

       kubectl -n dev logs deployment/workshop-api --tail=50

3. Check whether a synthetic traffic loop on /boom is still running
   (it generates ~30 % of 5xx by design).

### Mitigation
If the error rate started right after a rollout, roll back to the previous revision:

    kubectl -n dev rollout undo deployment/workshop-api
    kubectl -n dev rollout status deployment/workshop-api --timeout=5m

If the cause is the synthetic traffic on /boom, stop the traffic loop and wait
for the alert to clear.

### Verification
- The error-ratio panel returns to 0 on the dashboard
- The alert returns to Inactive on the Prometheus Alerts page
- `curl http://127.0.0.1:18080/health` returns `{"status":"UP"}` (port-forward active)

---

## Scenario 2: API not ready because the database is down

**Alert:** `HighErrorRate` and/or API pods failing readiness (readinessProbe checks
`/health`, which includes database availability).

### Symptoms
- `kubectl -n dev get pods` shows `workshop-mysql` not Running (CrashLoopBackOff,
  Pending, terminated) or the API pods at `0/1` ready
- API logs show "Communications link failure" to MySQL

### Quick checks
1. Pod status:

       kubectl -n dev get pods

2. MySQL logs:

       kubectl -n dev logs deployment/workshop-mysql --tail=20

3. Volume status:

       kubectl -n dev get pvc

### Mitigation
- If the MySQL pod was stopped or crashed, restart it:

      kubectl -n dev rollout restart deployment/workshop-mysql

- If the PVC is unbound, inspect events:

      kubectl -n dev describe pvc workshop-data

- The API does NOT need restarting: once MySQL answers again, the readiness
  probe brings the pods back automatically.

### Verification
- MySQL pod Running and ready, API pods ready (2/2)
- `/health` returns `UP`, `/programmers` returns an array
- Error-ratio panel back to 0