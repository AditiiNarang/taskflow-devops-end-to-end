# Lab 1: Multi-Container Networking & Reverse Proxy (Docker Compose & Nginx)

## 1. Objective
Containerize the **TaskFlow** (`React + Express + PostgreSQL + Redis`) application, isolate backend, database, and cache services on a user-defined Docker bridge network (`app-net`), and expose the application solely through an Nginx reverse proxy with proper client forwarding headers.

## 2. Architecture and Workflow
- **Client → Nginx (`frontend`, port `80:80`)**: Serves the compiled Vite/React static SPA from `/usr/share/nginx/html` and proxies `/api/` and `/health` over Docker DNS (`http://backend:3000`) with `Host`, `X-Real-IP`, `X-Forwarded-For`, and `X-Forwarded-Proto` headers.
- **Backend (`backend`, internal port `3000`)**: Express API (`backend/src/server.js`) connects to `postgres:5432` and `redis:6379` over `app-net`. No host ports are published for `backend`, `postgres`, or `redis`.
- **Database & Cache (`postgres:16-alpine`, `redis:7-alpine`)**: PostgreSQL initializes tables via `./backend/db/init.sql` mounted at `/docker-entrypoint-initdb.d/init.sql` and persists data in the named volume `postgres_data`. Redis caches `/api/tasks` responses for 30 seconds.

## 3. Files Created or Modified
- [frontend/Dockerfile](../../frontend/Dockerfile) — Multi-stage build (`node:22-alpine` builder → `nginx:1.27-alpine` runtime).
- [backend/Dockerfile](../../backend/Dockerfile) — Pinned `node:22-alpine` runtime using `npm install --omit=dev` and non-root `USER node`.
- [frontend/nginx.conf](../../frontend/nginx.conf) — Added `X-Forwarded-For` and `X-Forwarded-Proto` headers for `/api/` and forwarding headers for `/health`.
- [docker-compose.yml](../../docker-compose.yml) — Orchestrates `postgres`, `redis`, `backend`, and `frontend` on user-defined bridge network `app-net` with healthchecks, `depends_on`, `restart: unless-stopped`, and isolated internal ports.
- `.env` (gitignored) — Local PostgreSQL and JWT secrets derived from [.env.example](../../.env.example).

## 4. Commands Executed
```bash
# Build and start all services cleanly
docker compose up -d --build

# Verify Nginx config inside container
docker exec ssed-ese-mock-frontend-1 nginx -t

# Test health and end-to-end CRUD + Postgres/Redis cache flow
curl -sS http://127.0.0.1/health

# Recreate cleanly for 0 restart count and verify Lab 1 in WSL2 Ubuntu
docker compose up -d --force-recreate --wait
./verify.sh -c verify.env --suite lab1 --strict -v
```

## 5. Important Configurations
- **Bridge Network (`docker-compose.yml`)**: `networks: { app-net: { driver: bridge } }` enables automatic Docker embedded DNS (`127.0.0.11`) resolution for `backend`, `postgres`, and `redis`.
- **Nginx Proxy Headers (`frontend/nginx.conf`)**:
  - `proxy_set_header Host $host;`
  - `proxy_set_header X-Real-IP $remote_addr;`
  - `proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;`
  - `proxy_set_header X-Forwarded-Proto $scheme;`
- **Port Isolation**: Only `frontend` publishes `80:80`; `backend` (`3000`), `postgres` (`5432`), and `redis` (`6379`) expose zero host ports.

## 6. Verification Results
- **Live Functional Check**:
  - `GET http://127.0.0.1/` returned `HTTP/1.1 200 OK` (`Server: nginx/1.27.5`).
  - `GET http://127.0.0.1/health` returned `{"status":"ok","postgres":"ok","redis":"ok"}`.
  - Authenticated flow (`POST /api/auth/register`, `POST /api/auth/login`, `POST /api/tasks`, two `GET /api/tasks`, `PATCH /api/tasks/:id`, `DELETE /api/tasks/:id`) confirmed first read hit `source=postgres` and second read hit `source=redis-cache`.
- **Automated Verification (`./verify.sh -c verify.env --suite lab1 --strict -v`)**:
  - `TC1.1`–`TC1.9`: **9 Passed, 0 Failed, 0 Skipped — 18 / 18 points (100%)**.

## 7. Common Errors and Their Solutions
1. **CRLF line endings in Windows checkouts breaking `verify.sh` / `nginx.conf` in WSL2**: Fixed by configuring `git config core.autocrlf false` and normalizing shell/config files to LF (`\n`).
2. **Non-zero `RestartCount` in `TC1.4` after Docker Desktop daemon restart**: Containers with `restart: unless-stopped` increment `RestartCount` across daemon restarts. Recreating containers (`docker compose up -d --force-recreate --wait`) resets `RestartCount` to `0`.
3. **Avoid `npm ci` in Dockerfiles**: The repository intentionally omits `package-lock.json`; `npm install` must be used instead of `npm ci`.

## 8. Viva Questions with Concise Answers
1. **Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?**
   - User-defined bridge networks provide built-in automatic DNS resolution by service/container name (`backend`, `postgres`, `redis`), better isolation between unrelated container stacks, and configurable subnet/driver options, whereas the legacy default `bridge` lacks automatic name-based DNS resolution.
2. **Explain how Nginx acts as a reverse proxy in your setup and state the purpose of forwarding original client headers to the backend.**
   - Nginx terminates client HTTP requests on port `80`, serves static React assets directly, and forwards `/api/` and `/health` requests internally to `backend:3000` without exposing Express directly. `Host`, `X-Real-IP`, `X-Forwarded-For`, and `X-Forwarded-Proto` preserve the client's original host, IP address, proxy chain, and protocol (`http`/`https`) so the backend can log, rate-limit, and generate accurate redirects/URLs.

## 9. Screenshots or Evidence Required for Submission
- Output of `docker compose ps` showing `postgres`, `redis`, `backend`, and `frontend` healthy with only port `80` published.
- Output of `docker network inspect ssed-ese-mock_app-net` and `docker exec <frontend> nginx -t`.
- Browser screenshot of TaskFlow UI on `http://127.0.0.1` showing tasks loaded from `postgres` and `redis-cache`.
- Terminal output of `./verify.sh -c verify.env --suite lab1 --strict -v` showing `18 / 18 points (100%)`.
