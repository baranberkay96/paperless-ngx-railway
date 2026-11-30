# Deploy and Host Paperless-ngx with Railway

Paperless-ngx turns paper and PDF clutter into a searchable archive: it OCRs every document, tags and sorts it automatically and keeps the original safe. This template runs Paperless-ngx 3.5 on Railway with PostgreSQL, Redis, Gotenberg and Apache Tika, an admin account created for you and a persistent volume.

## About Hosting Paperless-ngx

Paperless-ngx is a Django application with a Celery worker, a scheduler and a folder consumer. It needs a database, a Redis broker and, for Word/Excel/PowerPoint files and emails, Apache Tika and Gotenberg. This template deploys the full upstream stack (the `postgres-tika` compose file of v3.5.1) on Railway's private network. Documents, the search index and the consume folder live on one volume at `/data`; the database runs in Railway's Postgres service. The admin user is created from a generated password before the web server starts, so there is never an open setup page.

## Common Use Cases

- A paperless home office: scan bills, contracts and letters, find them by full-text search
- A small-business archive for invoices and receipts with automatic tags and correspondents
- Converting Office files and emails into searchable PDF/A archives
- Mobile scanning with the Paperless mobile apps against your own server

## Dependencies for Paperless-ngx Hosting

- Paperless-ngx (web server, Celery worker, scheduler, consumer in one container)
- PostgreSQL 18 (Railway Postgres)
- Redis 8.2 (task queue)
- Gotenberg 8.38 (Office/email to PDF) and Apache Tika 3.3 (text extraction)

### Deployment Dependencies

- Paperless-ngx documentation: https://docs.paperless-ngx.com
- Configuration reference: https://docs.paperless-ngx.com/configuration/
- Source code: https://github.com/paperless-ngx/paperless-ngx
- Gotenberg: https://gotenberg.dev, Apache Tika: https://tika.apache.org

### Implementation Details

| Service | Image | Role |
|---|---|---|
| Paperless-ngx | `paperless-ngx:3.5.1` + start script (built from this repo) | Web UI/API, OCR worker, scheduler, consumer; volume `/data` |
| Postgres | `postgres-ssl:18` | Metadata database; volume |
| Redis | `redis:8.2` | Celery broker; volume |
| Gotenberg | `gotenberg/gotenberg:8.38.0` | Office and email conversion (private, JavaScript disabled) |
| Tika | `apache/tika:3.3.1.0` | Text extraction (private) |

**First sign-in.** Open the public domain and sign in as `admin` with the password from the `PAPERLESS_ADMIN_PASSWORD` variable on the Paperless-ngx service. Upload documents by drag and drop, through the mobile apps, by email (Mail settings) or the REST API.

**Passwords.** The variable is used only when the admin is first created; change it later in Paperless (profile menu). An empty or shorter-than-12-character value never creates a weak admin: a random password is used and the deploy log explains how to fix it.

**OCR languages.** `PAPERLESS_OCR_LANGUAGE` sets the language(s), e.g. `eng+deu`. Languages other than English, German, French, Italian and Spanish must also be listed in `PAPERLESS_OCR_LANGUAGES` (space-separated Tesseract codes, e.g. `tur`); they are installed at start.

**Resources.** Paperless-ngx idles around 500-700 MB RAM, Tika ~300 MB, Gotenberg ~100 MB. OCR of a large scan needs more RAM and CPU for a short time. Raise `PAPERLESS_TASK_WORKERS` for faster batch imports on bigger plans. The whole stack needs the Hobby plan (several services, more than Trial's limits in total).

**Backups.** Railway Postgres has volume backups on paid plans. For a portable full backup, run `document_exporter /usr/src/paperless/export` in the Paperless-ngx service (via `railway ssh`); the export lands in `/data/export` on the volume.

**Scaling.** Run one Paperless-ngx replica (documents live on its volume). Scale by raising task workers and the service's CPU/RAM.

**Upgrading.** All images are pinned by digest. To upgrade, change the Paperless-ngx image tag to a newer release from https://github.com/paperless-ngx/paperless-ngx/releases; migrations run automatically at start. Keep Gotenberg/Tika at the versions the release's compose files use.

### Why Deploy Paperless-ngx on Railway?

Railway runs the full Paperless-ngx stack (database, broker, Office conversion) with HTTPS and private networking from one click, so your document archive is online in minutes without managing a server. This is a community template, not affiliated with the Paperless-ngx project.
