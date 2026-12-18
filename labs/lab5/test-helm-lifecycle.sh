#!/usr/bin/env bash
set -euo pipefail

CHART="./helm/ssed-makeup"
RELEASE="ssed-release"

echo "=== 1. Strict Lint ==="
helm lint --strict "$CHART"

echo "=== 2. Install v1.0.0 (Revision 1) ==="
helm install "$RELEASE" "$CHART" --set image.tag=1.0.0 --wait --timeout 60s
helm history "$RELEASE"
kubectl get deployments,pods,svc -l "app.kubernetes.io/instance=${RELEASE}"

echo "=== 3. Upgrade to v2.0.0 (Revision 2) ==="
helm upgrade "$RELEASE" "$CHART" --set image.tag=2.0.0 --wait --timeout 60s
helm history "$RELEASE"
kubectl get deployment "${RELEASE}-ssed-makeup" -o jsonpath='{.spec.template.spec.containers[0].image}'; echo ""

echo "=== 4. Rollback to Revision 1 (Creates Revision 3) ==="
helm rollback "$RELEASE" 1 --wait --timeout 60s
helm history "$RELEASE"
kubectl get deployment "${RELEASE}-ssed-makeup" -o jsonpath='{.spec.template.spec.containers[0].image}'; echo ""

echo "=== 5. Uninstall Release ==="
helm uninstall "$RELEASE" --wait
kubectl get deployments,svc -l "app.kubernetes.io/instance=${RELEASE}"
