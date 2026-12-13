#!/usr/bin/env bash
# Deploy to a pre-provisioned namespace. The image must be available to the nodes.
set -euo pipefail
cd "$(dirname "$0")"
for tool in kubectl openssl curl jq; do
  if ! command -v "$tool" >/dev/null; then
    echo "Missing $tool" >&2
    exit 1
  fi
done

namespace=${1:?Usage: bash k8s/deploy.sh NAMESPACE IMAGE:COMMIT_SHA}
image=${2:?Supply the exact image tag built for this commit}
if [[ ! $image =~ ^[a-z0-9][a-z0-9._/-]*:([0-9a-f]{40})$ ]]; then
  echo 'Expected an image tagged with a full lowercase Git SHA.' >&2
  exit 1
fi
commit=${BASH_REMATCH[1]}
k() { kubectl --namespace "$namespace" "$@"; }

# Never overwrite the password tied to an existing MySQL volume.
secret=$(k get secret workshop-db --ignore-not-found -o name)
if [[ -z $secret ]]; then
  claim=$(k get pvc workshop-data --ignore-not-found -o name)
  if [[ -n $claim ]]; then
    echo 'Restore the workshop-db Secret for the existing MySQL volume.' >&2
    exit 1
  fi
  app_password=$(openssl rand -hex 32)
  root_password=$(openssl rand -hex 32)
  k create -f - <<EOF
apiVersion: v1
kind: Secret
metadata:
  name: workshop-db
type: Opaque
stringData:
  DB_PASSWORD: "$app_password"
  MYSQL_ROOT_PASSWORD: "$root_password"
EOF
  unset app_password root_password
fi

k apply -f config.yaml
k apply -f mysql.yaml
k rollout status deployment/workshop-mysql --timeout=5m
k apply -f service.yaml
sed -e "s|__IMAGE__|$image|g" -e "s|__COMMIT__|$commit|g" deployment.yaml | k apply -f -
k rollout status deployment/workshop-api --timeout=5m
k rollout history deployment/workshop-api
k get deployment workshop-api -o json | jq -e --arg image "$image" '
  .spec.template.spec.containers[0].image == $image and
  .status.updatedReplicas == 2 and .status.readyReplicas == 2
' >/dev/null

# An unused local port avoids collisions with a developer's running API.
log=$(mktemp)
kubectl --namespace "$namespace" port-forward --address 127.0.0.1 \
  service/workshop-api :8080 >"$log" 2>&1 &
forward_pid=$!
cleanup() {
  kill "$forward_pid" 2>/dev/null || true
  wait "$forward_pid" 2>/dev/null || true
  rm -f "$log"
}
trap cleanup EXIT
for attempt in {1..30}; do
  kill -0 "$forward_pid" 2>/dev/null || break
  port=$(sed -n 's/^Forwarding from 127\.0\.0\.1:\([0-9]*\) .*/\1/p' "$log" | head -n 1)
  if [[ -n $port ]]; then
    url="http://127.0.0.1:$port"
    if curl -fsS --max-time 5 "$url/health" | jq -e '.status == "UP"' >/dev/null &&
       curl -fsS --max-time 5 "$url/programmers" | jq -e 'type == "array"' >/dev/null; then
      echo "$image is ready (2 replicas). GET /health = UP, GET /programmers returned an array."
      exit 0
    fi
  fi
  sleep 2
done
cat "$log" >&2
echo 'API smoke test failed.' >&2
exit 1
