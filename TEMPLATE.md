# Paperless-ngx 3.5 Document Manager: Railway template spec

## Listing

| Field | Value |
|---|---|
| Name | **Paperless-ngx 3.5 Document Manager** |
| Description | Scan, OCR and search all your documents, with Office file support. (66 chars) |
| Category | Other |
| Icon | `https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/svg/paperless-ngx.svg` |
| Repo | `baranberkay96/paperless-ngx-railway` |

## Base market templates (checked 2026-11-30)

| Code | Deploys | Stack | Problems |
|---|---|---|---|
| `b72Thf` | 94 | paperless-ngx (untagged), bitnami/redis, postgres-ssl:latest | floating tags; no admin password set (empty user); s6 `/init` fails as non-PID 1 on Railway ("can only run as pid 1", reproduced) |
| `4gBjPt` | 26 | same + paperless-ai | literal secret key in template; same PID-1 problem |
| `paperless-ngx` | 16 | `:latest`, redis 8.2.1, postgres 18 | empty admin user, PID-1 problem, no Office support |

## Improvements over market templates

1. **Runs on Railway at all**: `railway-start.sh` runs the image's own s6 init scripts and the four service scripts (web server, Celery worker, scheduler, consumer) with a small bash supervisor, because s6-overlay's `/init` exits when it is not PID 1 (STANDARD 8.3).
2. Full upstream stack of `docker-compose.postgres-tika.yml` v3.5.1: Gotenberg 8.38 (JavaScript disabled, file allow-list as upstream) and Tika 3.3.1.0 for Office files and emails.
3. Admin created from a generated password; short/empty passwords lock instead of creating a weak admin (8.29/8.40); invalid `PAPERLESS_URL` falls back to the Railway domain instead of crashing Django.
4. `healthcheck.railway.app` added to `PAPERLESS_ALLOWED_HOSTS` (Django rejected Railway's probe otherwise); healthcheck `/accounts/login/`.
5. Waits up to 10 min for Postgres (upstream waits 60 s); all images pinned by digest; data, media, consume and export on one volume.

## Pinned versions

| Service | Source | Version |
|---|---|---|
| Paperless-ngx | `paperless-ngx:3.5.1@sha256:8508853b…06b9` + wrapper | 3.5.1 (2026-11-18) |
| Gotenberg | `gotenberg/gotenberg:8.38.0@sha256:c36cdd73…7b75` | as upstream compose |
| Tika | `apache/tika:3.3.1.0@sha256:90b7fa1d…e973` | as upstream compose |
| Postgres | `postgres-ssl:18.6@sha256:4fc833b4…c863` | Railway base |
| Redis | `redis:8.2.11@sha256:b0b01167…c8d` | Railway base |

## Resource estimate

Measured on the test deploy (2026-11-30, after consuming documents): Paperless-ngx 0.62 GB, Tika 0.22 GB, Gotenberg 0.11 GB, Postgres 0.11 GB, Redis 0.05 GB; CPU ~0.05 vCPU idle.

| Service | Idle RAM | Typical RAM | CPU |
|---|---|---|---|
| Paperless-ngx | 0.6 GB | 0.8-1.5 GB during OCR | bursts during OCR |
| Tika | 0.22 GB | 0.3-0.6 GB | low |
| Gotenberg | 0.11 GB | 0.2-0.4 GB (Chromium/LibreOffice) | bursts |
| Postgres | 0.11 GB | 0.2 GB | low |
| Redis | 0.05 GB | 0.05 GB | low |

Estimated cost: idle ≈ $11/month RAM + volumes; typical ≈ $15-25/month. Minimum plan: Hobby (5 services).

## Verification checklist

- [x] All 5 services SUCCESS; `/accounts/login/` healthcheck.
- [x] API anonymous 401, wrong password 401, generated admin 200.
- [x] RTF upload → Tika text extraction → Gotenberg PDF conversion → document 1 consumed; full-text search finds it.
- [x] `PAPERLESS_ADMIN_PASSWORD=abc` (8.29): redeploy checked (see report).
- [ ] Post-publish deploy: not run (publishing blocked by the workspace live-template limit).

## Open questions

- Mail fetching needs outbound IMAP (fine) but notification email needs SMTP (Pro only).
- `document_exporter` backups are manual (exporter needs the media volume; no separate cron service possible).
