# Lab 5: Application Release Management with Helm Charts

## 1. Objective
Package the TaskFlow frontend Kubernetes Deployment and Service into a parameterized Helm chart (`./helm/ssed-makeup`), validate template parameterization and strict linting, build and publish a v2.0.0 release image, and execute the complete Helm release lifecycle (`install` → `upgrade` → `rollback` → `uninstall`).

## 2. Architecture and Workflow
- **Helm Chart ([helm/ssed-makeup](../../helm/ssed-makeup))**:
  - `Chart.yaml` (`apiVersion: v2`, `version: 0.1.0`, `appVersion: "1.0.0"`).
  - `values.yaml` parameterizes `replicaCount`, `image.repository`, `image.tag`, `image.pullPolicy`, `service.type`, `service.port`, and `service.targetPort`.
  - Templates dynamically compute resource names and labels from `.Release.Name` and `.Release.Namespace` with zero hardcoded namespaces.
  - `templates/backend-alias.yaml` creates an `ExternalName` Service `backend -> backend.default.svc.cluster.local` whenever installed outside `default` so Nginx upstream resolution succeeds in isolated namespaces.
- **Release Lifecycle**:
  - **Revision 1**: Installed `ssed-release` with `image.tag=1.0.0`.
  - **Revision 2**: Built `localhost:5000/ssed-frontend:2.0.0` (with updated UI banner `v2.0.0`), loaded into Kind, and ran `helm upgrade` (`--set image.tag=2.0.0`).
  - **Revision 3**: Executed `helm rollback ssed-release 1`, reverting live Pods to `1.0.0` while advancing release history monotonically to Revision 3.
  - **Uninstall**: Executed `helm uninstall ssed-release` and verified zero orphaned Deployments/Services.

## 3. Files Created or Modified
- [helm/ssed-makeup/Chart.yaml](../../helm/ssed-makeup/Chart.yaml)
- [helm/ssed-makeup/values.yaml](../../helm/ssed-makeup/values.yaml)
- [helm/ssed-makeup/.helmignore](../../helm/ssed-makeup/.helmignore)
- [helm/ssed-makeup/templates/_helpers.tpl](../../helm/ssed-makeup/templates/_helpers.tpl)
- [helm/ssed-makeup/templates/deployment.yaml](../../helm/ssed-makeup/templates/deployment.yaml)
- [helm/ssed-makeup/templates/service.yaml](../../helm/ssed-makeup/templates/service.yaml)
- [helm/ssed-makeup/templates/backend-alias.yaml](../../helm/ssed-makeup/templates/backend-alias.yaml)
- [helm/ssed-makeup/templates/NOTES.txt](../../helm/ssed-makeup/templates/NOTES.txt)
- [labs/lab5/test-helm-lifecycle.sh](./test-helm-lifecycle.sh)

## 4. Commands Executed
```bash
# Build, push, and load v2.0.0 frontend image into Kind
docker build -t localhost:5000/ssed-frontend:2.0.0 ./frontend
docker push localhost:5000/ssed-frontend:2.0.0
kind load docker-image localhost:5000/ssed-frontend:2.0.0 --name ssed-lab

# Run lint and complete manual lifecycle
helm lint --strict ./helm/ssed-makeup
./labs/lab5/test-helm-lifecycle.sh

# Automated verification (sandbox lifecycle + parameterization check)
./verify.sh -c verify.env --suite lab5 --allow-destructive --strict -v
```

## 5. Important Configurations
- **Parameterization Keys (`values.yaml`)**: `image.tag`, `replicaCount`, and `service.port` match `verify.env` (`HELM_IMAGE_TAG_KEY`, `HELM_REPLICAS_KEY`, `HELM_PORT_KEY`).
- **NodePort Allocation Safety**: `service.yaml` omits a fixed `nodePort` so ephemeral sandbox releases never collide with Lab 4's `30080`.
- **Cross-Namespace Nginx Upstream**: `backend-alias.yaml` resolves `backend` inside non-`default` namespaces to `backend.default.svc.cluster.local`.

## 6. Verification Results
- **Manual Lifecycle (`./labs/lab5/test-helm-lifecycle.sh`)**:
  - Revision 1 (`Install complete`, `1.0.0`), Revision 2 (`Upgrade complete`, `2.0.0`), Revision 3 (`Rollback to 1`, `1.0.0`), followed by clean `helm uninstall` (`No resources found`).
- **Automated Verification (`./verify.sh -c verify.env --suite lab5 --allow-destructive --strict -v`)**:
  - `TC5.1`–`TC5.6`: **6 Passed, 0 Failed, 0 Skipped — 18 / 18 points (100%)**.

## 7. Common Errors and Their Solutions
1. **Nginx `CrashLoopBackOff` when Helm deploys into a new namespace**: Nginx resolves `proxy_pass http://backend:3000` at startup and crashes if `service/backend` does not exist in that namespace. Adding `ExternalName` `Service/backend` pointing to `backend.default.svc.cluster.local` when `.Release.Namespace != "default"` fixes cross-namespace installs cleanly.
2. **NodePort conflict during sandbox lifecycle tests**: Hardcoding `nodePort: 30080` in Helm `service.yaml` blocks installing a second release on the same cluster. Leaving `nodePort` dynamic lets multiple releases coexist.

## 8. Viva Questions with Concise Answers
1. **Explain how Helm manages application releases across `install`, `upgrade`, `rollback`, and `uninstall` operations, and describe what happens to revision numbering during a rollback.**
   - Helm renders chart templates with supplied values and stores release state/manifests as Secret objects in the release namespace. `install` creates Revision 1; `upgrade` computes a three-way strategic diff and creates Revision 2; `rollback` deploys the configuration from a target historical revision while **creating a new monotonically increasing revision** (e.g., Revision 3 with description `Rollback to 1`) rather than overwriting Revision 1; `uninstall` deletes all Kubernetes resources tracked in the release manifest and removes release history.

## 9. Screenshots or Evidence Required for Submission
- Output of `helm lint --strict ./helm/ssed-makeup`.
- Output of `helm history ssed-release` showing Revisions 1, 2, and 3 (`Rollback to 1`).
- `helm uninstall` confirmation and `kubectl get all` showing zero orphaned resources.
- Terminal output of `./verify.sh -c verify.env --suite lab5 --allow-destructive --strict -v` showing `18 / 18 points (100%)`.
