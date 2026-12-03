# flask

A [Flask](https://flask.palletsprojects.com/) 3.1 app (Python 3.15) with optional
SQL database support, served by gunicorn on port 80.

- Entry point: `app.py` (the `app` object); pages in `templates/` (Jinja),
  files in `static/`
- Health check: `GET /health`; DB status: `GET /db-status`

## Database (optional)

Set by the platform via `DATABASE_URL` (`mysql://...` or `postgresql://...`).
If unset, the app runs without a database. Drivers: PostgreSQL (`psycopg`) and
MySQL (`PyMySQL`), connected through SQLAlchemy 2.1 (`get_engine()` in `app.py`).

## Packages

`requirements.txt` pins the versions. `pip install` reads `PIP_INDEX_URL` (the
offline PyPI mirror during the competition). Add dependencies to
`requirements.txt`.

## Local run

    pip install -r requirements.txt
    flask --app app run --debug
