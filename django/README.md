# django

A minimal [Django](https://www.djangoproject.com/) 6.1 project (Python 3.15) with
optional SQL database support, served by gunicorn on port 80.

- Settings: `config/settings.py`  ·  URLs: `config/urls.py`
- Health check: `GET /health`; DB status: `GET /db-status`
- Admin CLI: `python manage.py <command>`

## Database (optional)

Set by the platform via `DATABASE_URL` (`mysql://...` or `postgresql://...`),
parsed with `dj-database-url`. If unset, the app runs with no database. Drivers:
PostgreSQL (`psycopg`) and MySQL (`PyMySQL`, installed as MySQLdb).

With a database, the container runs `python manage.py migrate` at start, then
serves. Create the migrations locally (`python manage.py makemigrations`) and
push the migration files with the models. A marking copy of the database
(`WS_MARKING=1`) is never migrated.

## Static files

CSS, JavaScript and images go in a `static/` folder inside your app (or a folder you list in `STATICFILES_DIRS`)
and are linked with `{% load static %}` / `{% static 'site.css' %}`. The build collects them
(`collectstatic`, into `staticfiles/`) and the app serves them at `/static/...` with WhiteNoise, also with
`DEBUG` off.

## CSRF

On for every form, as in the Laravel, Yii and CodeIgniter templates: put `{% csrf_token %}` in each form. A view that is
a JSON API (called by a script, not a form) is marked `@csrf_exempt` (`django.views.decorators.csrf`).

## Packages

`requirements.txt` pins the versions. `pip install` reads `PIP_INDEX_URL` (the
offline PyPI mirror during the competition). Add dependencies to
`requirements.txt`.
