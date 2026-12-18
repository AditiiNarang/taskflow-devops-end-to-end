# Lab 6: Observability, Alerting & Dashboards (Prometheus & Grafana)

## 1. Objective
Deploy a complete Prometheus and Grafana observability stack alongside TaskFlow to collect application HTTP metrics (`/metrics`), host system telemetry (`node-exporter`), and container metrics (`cadvisor`), configure alerting rules for elevated latency and downtime/5xx errors, build a multi-panel Grafana dashboard, and validate incident detection safely.

## 2. Architecture and Workflow
- **Metrics Instrumentation (`backend/src/metrics.js`, `GET /metrics`)**: Exposes `http_requests_total{method,route,status}` (counter) and `http_request_duration_seconds_{bucket,sum,count}` (histogram).
- **Prometheus ([monitoring/prometheus.yml](../../monitoring/prometheus.yml), port `9090`)**: Attached to both `ssed-ese-mock_app-net` (external) and `monitoring_monitoring-net`, scraping `prometheus:9090`, `backend:3000/metrics`, `node-exporter:9100`, and `cadvisor:8080` every `5s`.
- **Alerting Rules ([monitoring/alerts.yml](../../monitoring/alerts.yml))**:
  - `TaskFlowHighLatency` (avg request duration > `250ms` over 1m for `10s`).
  - `TaskFlowBackendDown` (`up{job="taskflow-backend"} == 0` for `10s`).
  - `TaskFlowHigh5xxErrorRate` (`sum(rate(http_requests_total{status=~"5.."}[1m])) > 0` for `10s`).
- **Grafana ([monitoring/docker-compose.yml](../../monitoring/docker-compose.yml), port `3001:3000`)**: Auto-provisions Prometheus datasource (`uid=prometheus`) and `TaskFlow Observability Dashboard` (`6` panels: throughput, p95 latency, 4xx/5xx error rate, host & Docker CPU utilization, host & Docker memory working set, and target `up` status).

## 3. Files Created or Modified
- [monitoring/docker-compose.yml](../../monitoring/docker-compose.yml)
- [monitoring/prometheus.yml](../../monitoring/prometheus.yml)
- [monitoring/alerts.yml](../../monitoring/alerts.yml)
- [monitoring/grafana/provisioning/datasources/prometheus.yml](../../monitoring/grafana/provisioning/datasources/prometheus.yml)
- [monitoring/grafana/provisioning/dashboards/dashboards.yml](../../monitoring/grafana/provisioning/dashboards/dashboards.yml)
- [monitoring/grafana/dashboards/taskflow-observability.json](../../monitoring/grafana/dashboards/taskflow-observability.json)

## 4. Commands Executed
```bash
# Start monitoring stack and validate alert rules
docker compose -f ./monitoring/docker-compose.yml up -d
docker exec ssed-prometheus promtool check rules /etc/prometheus/alerts.yml

# Generate traffic and verify Lab 6 normal state
ab -n 400 -c 10 http://127.0.0.1/health
./verify.sh -c verify.env --suite lab6 --strict -v

# Incident simulation: stop backend to trigger TaskFlowBackendDown
docker compose stop backend
# Wait ~21s -> TaskFlowBackendDown transitions inactive -> pending -> firing
REQUIRE_FIRING_ALERT=true ./verify.sh -c verify.env --suite lab6 --strict -v

# Recover backend cleanly
docker compose up -d --force-recreate --wait
```

## 5. Important Configurations
- **Shared Network**: `prometheus` joins external network `ssed-ese-mock_app-net` so it resolves `backend:3000` over Docker DNS without exposing backend port `3000` to the host.
- **Port Allocation**: Grafana (`3001:3000`), Prometheus (`9090`), Node Exporter (`9100`), cAdvisor (`8085:8080`). Grafana is mapped to host port `3001` (with `GRAFANA_URL="http://127.0.0.1:3001"` in [verify.env](../../verify.env)) so host port `3000` stays closed for Lab 1 `TC1.7` (`assert_port_closed 127.0.0.1 3000`) when all six labs run concurrently.
- **Grafana Provisioning**: Datasource and dashboard JSON are mounted read-only under `/etc/grafana/provisioning` and `/var/lib/grafana/dashboards` for reproducible IaC startup.

## 6. Verification Results
- **Rule Syntax Validation**: `promtool check rules /etc/prometheus/alerts.yml` reported `SUCCESS: 3 rules found`.
- **Normal State Verification**: `./verify.sh -c verify.env --suite lab6 --strict -v` passed **5/5 (`17 / 17 points`, 100%)** with `4` UP targets (`cadvisor`, `node-exporter`, `prometheus`, `taskflow-backend`) and `6` Grafana panels (`8` active PromQL queries).
- **Safe Incident Simulation**:
  - Stopping `backend` caused `TaskFlowBackendDown` to enter `pending` at `t+12s` and `firing` at `t+21s` (`Active Since: 2026-12-18T06:55:04Z`, `Value: 0`, captured in [lab6-prometheus-alerts-firing.png](../../screenshots/lab6-prometheus-alerts-firing.png)).
  - Running `REQUIRE_FIRING_ALERT=true ./verify.sh -c verify.env --suite lab6 --strict -v` passed **5/5 (`17 / 17 points`, 100%)**.
  - Starting `backend` cleanly resolved the alert and restored all 4 targets to `up`.

## 7. Common Errors and Their Solutions
1. **cAdvisor container `name` labels missing on Docker Desktop (WSL2 containerd + cgroup v2)**: Docker Desktop exposes aggregate cgroup stats at `id="/docker"` and per-container cgroups for CRI pods without populating Docker container `name=` labels. Querying `id="/docker"` alongside `node-exporter` host metrics ensures every dashboard panel displays live values.
2. **Prometheus unable to resolve `backend:3000`**: Leaving `prometheus` solely on `monitoring-net` prevents DNS resolution to `backend`. Attaching `prometheus` to `ssed-ese-mock_app-net` resolves `backend:3000/metrics`.
3. **Lab 1 `TC1.7` false positive when Grafana runs on host port `3000`**: During `--suite all`, `TC1.7` verifies `127.0.0.1:3000` is closed on the host (`BACKEND_INTERNAL_PORT`). Mapping Grafana to host port `3001:3000` and updating `GRAFANA_URL` in `verify.env` lets Labs 1–6 pass 100/100 concurrently.

## 8. Viva Questions with Concise Answers
1. **Differentiate between Prometheus and Grafana in a monitoring architecture.**
   - **Prometheus** is a time-series metrics scraper, TSDB storage engine, PromQL evaluator, and alert-rule evaluation engine (`pull` model over HTTP `/metrics`). **Grafana** is a visualization and dashboarding layer that queries data sources such as Prometheus via PromQL to render time-series graphs, stats, and unified operational views.
2. **Explain how metrics, alerts, and dashboards work together to detect, notify, and diagnose slow response times and intermittent failures.**
   - **Metrics** continuously emit quantitative counters and latency histograms (`http_requests_total`, `http_request_duration_seconds_bucket`). **Alerts** evaluate PromQL thresholds continuously (`for: 10s`) and trigger notifications (`pending` → `firing`) when SLOs breach (e.g., high latency or `up == 0` / `5xx` spikes). **Dashboards** correlate throughput, p95 latency, error rate, and host/container CPU & memory on a single timeline so engineers can pinpoint whether slowness stems from traffic spikes, resource saturation, or failing dependencies.

## 9. Screenshots or Evidence Required for Submission
- Prometheus Targets page (`http://localhost:9090/targets`) showing all 4 targets `UP`.
- Prometheus Alerts page (`http://localhost:9090/alerts`) showing `TaskFlowBackendDown` in `FIRING` state during the incident simulation.
- Grafana `TaskFlow Observability Dashboard` (`http://localhost:3001/d/taskflow-observability`) showing live populated panels.
- Terminal output of `./verify.sh -c verify.env --suite lab6 --strict -v` showing `17 / 17 points (100%)`.
