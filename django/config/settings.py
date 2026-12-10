"""Minimal Django settings with OPTIONAL database support.

The database is driven by the DATABASE_URL environment variable injected by the
platform (mysql://... or postgresql://...?sslmode=disable). If unset, the app
runs with no database configured and still serves / and /health.
"""
import os
from pathlib import Path

# Route Django's MySQL backend through PyMySQL (pure-python, no compile step).
try:
    import pymysql
    pymysql.install_as_MySQLdb()
except ImportError:
    pass

BASE_DIR = Path(__file__).resolve().parent.parent

SECRET_KEY = os.getenv("SECRET_KEY", "dev-insecure-change-me")
DEBUG = os.getenv("DEBUG", "") == "1"
ALLOWED_HOSTS = ["*"]

INSTALLED_APPS = [
    "django.contrib.contenttypes",
    "django.contrib.auth",
    "django.contrib.staticfiles",
]

MIDDLEWARE = [
    # Static files (collected into STATIC_ROOT when the image is built) served by the app itself, DEBUG off too
    "whitenoise.middleware.WhiteNoiseMiddleware",
    "django.middleware.common.CommonMiddleware",
    # CSRF on for every form, as in the Laravel, Yii and CodeIgniter templates ({% csrf_token %}; @csrf_exempt for a
    # JSON API view)
    "django.middleware.csrf.CsrfViewMiddleware",
]

# The site is reached over HTTPS through the server's proxy, which forwards plain HTTP: the proxy's header says the
# request was secure, so the CSRF check's origin (https://<site>) matches.
SECURE_PROXY_SSL_HEADER = ("HTTP_X_FORWARDED_PROTO", "https")

ROOT_URLCONF = "config.urls"
WSGI_APPLICATION = "config.wsgi.application"

TEMPLATES = [{
    "BACKEND": "django.template.backends.django.DjangoTemplates",
    "DIRS": [],
    "APP_DIRS": True,
    "OPTIONS": {"context_processors": []},
}]

# DB is optional: only configure a default connection when DATABASE_URL is set.
DATABASE_URL = os.getenv("DATABASE_URL", "").strip()
if DATABASE_URL:
    import dj_database_url
    DATABASES = {"default": dj_database_url.parse(DATABASE_URL, conn_max_age=60)}
else:
    DATABASES = {}

STATIC_URL = "static/"
STATIC_ROOT = BASE_DIR / "staticfiles"
DEFAULT_AUTO_FIELD = "django.db.models.BigAutoField"
