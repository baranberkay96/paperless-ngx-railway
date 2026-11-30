# NOTICE: Paperless-ngx template

## Software deployed

| Component | Licence | Source |
|---|---|---|
| Paperless-ngx 3.5.1 | GPL-3.0 (© Paperless-ngx contributors) | official image `ghcr.io/paperless-ngx/paperless-ngx:3.5.1`, used unmodified |
| Gotenberg 8.38.0 | MIT (© Julien Neuhart) | official image `gotenberg/gotenberg:8.38.0` |
| Apache Tika Server 3.3.1.0 | Apache-2.0 | official image `apache/tika:3.3.1.0` |
| PostgreSQL 18 | PostgreSQL Licence | Railway's `postgres-ssl` image |
| Redis 8.2 | RSALv2/SSPLv1/AGPLv3 (Redis 8) | official `redis` image |

## Written for this template

`services/paperless/paperless-start.sh`, `services/to-template.py` (adapted from our own Mongo Express template), `template.json`, `README.md`, `TEMPLATE.md`, this file. MIT, © 2026 the template author. Nothing is built; the start command runs the image's own `/init`.

## Upstream sources checked (2026-11-30, read only; nothing was executed locally)

- `paperless-ngx/paperless-ngx` v3.5.1: `Dockerfile`, `docker/compose/docker-compose.postgres-tika.yml` (service set and Gotenberg/Tika versions and flags), `docker/rootfs/etc/s6-overlay/s6-rc.d/*` (init and service commands), `src/documents/management/commands/manage_superuser.py`.
- Registry digests of all images; Railway's Postgres/Redis base services (`_railway-base`).

## Market templates reviewed

`b72Thf` (Paperless), `4gBjPt` (paperless-AI), `paperless-ngx`: topology and variables only. Nothing was copied.

## Names and affiliation

Community template, not affiliated with or endorsed by the Paperless-ngx project, Gotenberg or the Apache Software Foundation. Icons from homarr-labs/dashboard-icons (Apache-2.0).
