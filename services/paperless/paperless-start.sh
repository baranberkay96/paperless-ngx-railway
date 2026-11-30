# Paperless-ngx start (Railway). Runs before the image's own s6 /init.
# The admin account is always created from a usable password; no deploy-form
# value stops the deploy.
log() { echo "[paperless-start] $*"; }
rnd() { head -c 48 /dev/urandom | base64 | tr -dc A-Za-z0-9 | head -c 40; }
case "${PORT:-}" in
"" | *[!0-9]*) log "PORT=${PORT:-} is not a number, using 8000"; export PORT=8000 ;;
esac
export PAPERLESS_PORT="$PORT"
U="${PAPERLESS_ADMIN_USER:-}"
case "$U" in
"" | *[!A-Za-z0-9._@+-]*) log "WARNING: PAPERLESS_ADMIN_USER is empty or invalid, using admin"; export PAPERLESS_ADMIN_USER=admin ;;
esac
P="${PAPERLESS_ADMIN_PASSWORD:-}"
if [ ${#P} -lt 12 ] || [ ${#P} -gt 128 ]; then
log "WARNING: PAPERLESS_ADMIN_PASSWORD must be 12-128 characters (got ${#P})."
log "On a new install the admin gets a random password nobody knows (login LOCKED)."
log "Fix: set PAPERLESS_ADMIN_PASSWORD (12-128 characters), delete the volume data or reset it with: railway ssh, then python3 manage.py changepassword (in /usr/src/paperless/src)."
export PAPERLESS_ADMIN_PASSWORD="$(rnd)"
fi
unset P U
K="${PAPERLESS_SECRET_KEY:-}"
if [ ${#K} -lt 32 ]; then
log "WARNING: PAPERLESS_SECRET_KEY is shorter than 32 characters; using a random one (sessions end on every restart)."
export PAPERLESS_SECRET_KEY="$(rnd)$(rnd)"
fi
unset K
for V in PAPERLESS_DATA_DIR PAPERLESS_MEDIA_ROOT PAPERLESS_CONSUMPTION_DIR; do
D="$(printenv "$V")"
case "$D" in
/data/*) ;;
*) log "WARNING: $V=$D is not on the volume (/data); using the default"; unset "$V" ;;
esac
done
export PAPERLESS_DATA_DIR="${PAPERLESS_DATA_DIR:-/data/data}" PAPERLESS_MEDIA_ROOT="${PAPERLESS_MEDIA_ROOT:-/data/media}" PAPERLESS_CONSUMPTION_DIR="${PAPERLESS_CONSUMPTION_DIR:-/data/consume}"
mkdir -p "$PAPERLESS_DATA_DIR" "$PAPERLESS_MEDIA_ROOT" "$PAPERLESS_CONSUMPTION_DIR" /data/export
rm -rf /data/lost+found
rmdir /usr/src/paperless/export 2>/dev/null; ln -sfn /data/export /usr/src/paperless/export 2>/dev/null; chown paperless:paperless /data/export 2>/dev/null || true
log "admin $PAPERLESS_ADMIN_USER; port $PORT; data on /data"
exec /init
