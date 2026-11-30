# Paperless-ngx for Railway: the official image with a start script that runs
# the image's own init and service scripts without s6's PID-1 init (Railway's
# podman-init is PID 1, and s6-overlay's /init refuses to start then).
FROM ghcr.io/paperless-ngx/paperless-ngx:3.5.1@sha256:8508853b8a0f8394074260957d0be186c8c64f346973b24a7583de4580f306b9

COPY --chmod=0755 railway-start.sh /usr/local/bin/railway-start.sh
RUN bash -n /usr/local/bin/railway-start.sh \
 && for s in init-env-file init-modify-user init-folders init-system-checks init-tesseract-langs init-wait-for-db \
             init-wait-for-redis init-migrations init-superuser init-search-index init-llmindex-migrate \
             svc-webserver svc-worker svc-scheduler svc-consumer; do \
      test -f /etc/s6-overlay/s6-rc.d/$s/run || { echo "missing upstream script $s"; exit 1; }; done

ENTRYPOINT ["/usr/local/bin/railway-start.sh"]
CMD []
