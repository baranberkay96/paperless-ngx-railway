#!/bin/bash
# Paperless-ngx start (Railway).
# Railway's init is PID 1, so s6-overlay's /init cannot run. This script runs
# the image's own s6 init scripts in their declared order (with bash, so the
# with-contenv shebang is not needed), then keeps the four upstream services
# (web server, Celery worker, scheduler, consumer) running.
# No deploy-form value stops the deploy: bad values fall back or lock the admin.
set -u
log() { echo "[railway-start] $*"; }
warn() { echo "[railway-start] WARNING: $*" >&2; }
rnd() { head -c 48 /dev/urandom | base64 | tr -dc A-Za-z0-9 | head -c 40; }
S6=/etc/s6-overlay/s6-rc.d
export PATH="/command:$PATH"
export PAPERLESS_SRC_DIR=/usr/src/paperless/src HOME=/usr/src/paperless
unset USER_IS_NON_ROOT

case "${PORT:-}" in
'' | *[!0-9]*) warn "PORT='${PORT:-}' is not a number; using 8000"; PORT=8000 ;;
esac
export PORT PAPERLESS_PORT="$PORT"

case "${PAPERLESS_ADMIN_USER:-}" in
'' | *[!A-Za-z0-9._@+-]*) warn "PAPERLESS_ADMIN_USER is empty or invalid; using admin"; export PAPERLESS_ADMIN_USER=admin ;;
esac
p=${PAPERLESS_ADMIN_PASSWORD:-}
if [ "${#p}" -lt 12 ] || [ "${#p}" -gt 128 ]; then
	warn "PAPERLESS_ADMIN_PASSWORD must be 12-128 characters (got ${#p})."
	warn "On a new install the admin gets a random password nobody knows (login LOCKED)."
	warn "Fix: set PAPERLESS_ADMIN_PASSWORD before the first start, or later: railway ssh, cd /usr/src/paperless/src, python3 manage.py changepassword ${PAPERLESS_ADMIN_USER}."
	export PAPERLESS_ADMIN_PASSWORD="$(rnd)"
fi
unset p
k=${PAPERLESS_SECRET_KEY:-}
if [ "${#k}" -lt 32 ]; then
	warn "PAPERLESS_SECRET_KEY is shorter than 32 characters; using a random one (sessions end on every restart)."
	export PAPERLESS_SECRET_KEY="$(rnd)$(rnd)"
fi
unset k
url=${PAPERLESS_URL:-}
case "$url" in
http://?* | https://?*) ;;
*)
	if [ -n "${RAILWAY_PUBLIC_DOMAIN:-}" ]; then
		[ -n "$url" ] && warn "PAPERLESS_URL='$url' is not an http(s) URL; using https://$RAILWAY_PUBLIC_DOMAIN"
		export PAPERLESS_URL="https://$RAILWAY_PUBLIC_DOMAIN"
	else
		unset PAPERLESS_URL
	fi
	;;
esac
unset url
# Railway's healthcheck sends Host: healthcheck.railway.app.
if [ -n "${PAPERLESS_URL:-}" ] || [ -n "${PAPERLESS_ALLOWED_HOSTS+x}" ]; then
	export PAPERLESS_ALLOWED_HOSTS="${PAPERLESS_ALLOWED_HOSTS:+$PAPERLESS_ALLOWED_HOSTS,}healthcheck.railway.app"
fi
for v in PAPERLESS_DATA_DIR PAPERLESS_MEDIA_ROOT PAPERLESS_CONSUMPTION_DIR; do
	case "${!v:-}" in
	/data/*) ;;
	*) warn "$v='${!v:-}' is not on the volume (/data); using the default"; unset "$v" ;;
	esac
done
export PAPERLESS_DATA_DIR="${PAPERLESS_DATA_DIR:-/data/data}" \
	PAPERLESS_MEDIA_ROOT="${PAPERLESS_MEDIA_ROOT:-/data/media}" \
	PAPERLESS_CONSUMPTION_DIR="${PAPERLESS_CONSUMPTION_DIR:-/data/consume}"
rm -rf /data/lost+found
mkdir -p /data/export
rmdir /usr/src/paperless/export 2>/dev/null; ln -sfn /data/export /usr/src/paperless/export
chown paperless:paperless /data/export

# Postgres and Redis may still be starting (services deploy in parallel); the
# upstream wait gives up after 60 s, so wait longer here first.
host=${PAPERLESS_DBHOST:-localhost} port=${PAPERLESS_DBPORT:-5432}
for i in $(seq 1 300); do
	pg_isready -q -t 3 -h "$host" -p "$port" && break
	[ $((i % 15)) = 1 ] && log "waiting for Postgres at $host:$port"
	sleep 2
done

run_init() {
	log "init: $1"
	bash "$S6/$1/run" || { warn "init step $1 failed; exiting so Railway restarts the service"; exit 1; }
}
for step in init-env-file init-modify-user init-folders init-system-checks init-tesseract-langs init-wait-for-db \
	init-wait-for-redis init-migrations init-superuser init-search-index init-llmindex-migrate; do
	run_init "$step"
done
unset PAPERLESS_ADMIN_PASSWORD

keep() { # restart a service script when it exits
	local name=$1
	while :; do
		bash "$S6/$name/run"
		warn "$name exited ($?); restarting in 3 s"
		sleep 3
	done
}
pids=()
for svc in svc-webserver svc-worker svc-scheduler svc-consumer; do
	keep "$svc" &
	pids+=($!)
done
log "Paperless-ngx running on port $PORT"
trap 'log "stopping"; kill -TERM "${pids[@]}" 2>/dev/null; pkill -TERM -f "granian|celery|document_consumer"; sleep 10; exit 0' TERM INT
wait
