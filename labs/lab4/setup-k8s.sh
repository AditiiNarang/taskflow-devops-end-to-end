#!/usr/bin/env bash
set -euo pipefail

if ! kind get clusters | grep -qx "ssed-lab"; then
  kind create cluster --config ./labs/lab4/kind-config.yaml
fi

kubectl config use-context kind-ssed-lab

for img in \
  localhost:5000/ssed-frontend:1.0.0 \
  localhost:5000/ssed-backend:1.0.0; do
  kind load docker-image "$img" --name ssed-lab
done

kubectl create secret generic taskflow-secrets \
  --from-env-file=./.env \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl apply -f ./k8s
kubectl rollout status deployment/postgres --timeout=120s
kubectl rollout status deployment/redis --timeout=120s
kubectl rollout status deployment/ssed-backend --timeout=120s
kubectl rollout status deployment/ssed-frontend --timeout=120s
kubectl get pods,svc,endpoints -o wide
