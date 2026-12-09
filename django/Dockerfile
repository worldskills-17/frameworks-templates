# django - Python app. PIP_INDEX_URL points at the offline PyPI mirror (devpi)
# during competition builds; defaults to PyPI for local/online builds.
FROM python:3.15-slim

ARG PIP_INDEX_URL=https://pypi.org/simple/
ARG PIP_TRUSTED_HOST=
ENV PIP_INDEX_URL=${PIP_INDEX_URL} \
    PIP_TRUSTED_HOST=${PIP_TRUSTED_HOST} \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PYTHONUNBUFFERED=1 \
    DJANGO_SETTINGS_MODULE=config.settings

WORKDIR /app
COPY requirements.txt ./
RUN for i in 1 2 3; do pip install --no-cache-dir -r requirements.txt && break; [ "$i" = "3" ] && exit 1; sleep $((i*3)); done
COPY . .
# Static files (each app's static/ folder, STATICFILES_DIRS) collected for WhiteNoise, which serves them in production
RUN python manage.py collectstatic --noinput

EXPOSE 80
# Start-up: with a database (DATABASE_URL set), apply the migrations before serving, so models pushed
# with their migration files get their tables. WS_MARKING=1 (the server's marking copy of the database)
# never migrates: the restored database is served exactly as it was captured.
CMD ["sh", "-c", "if [ -n \"$DATABASE_URL\" ]; then if [ \"$WS_MARKING\" = 1 ]; then echo 'Marking mode (WS_MARKING=1) - serving restored database as-is; skipping migrations'; else python manage.py migrate --noinput || echo '[WARN] migrate failed - starting without it'; fi; fi; exec gunicorn config.wsgi:application --bind 0.0.0.0:80 --workers 2"]
