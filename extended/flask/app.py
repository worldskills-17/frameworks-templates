"""flask: a Flask app with optional SQL database support, served by gunicorn on port 80.

The database is optional and driven by the DATABASE_URL environment variable injected by the platform
(mysql://... or postgresql://...?sslmode=disable). If unset, the app runs without a database.
"""
import os

from flask import Flask, jsonify, render_template

app = Flask(__name__)
_engine = None


def engine_url():
    """Return (sqlalchemy_url, engine_name). engine_name is 'none' when DATABASE_URL is unset."""
    raw = os.getenv("DATABASE_URL", "").strip()
    if not raw:
        return None, "none"
    if raw.startswith(("postgresql://", "postgres://")):
        return "postgresql+psycopg://" + raw.split("://", 1)[1], "postgres"
    if raw.startswith("mysql://"):
        # SQLAlchemy needs a driver dialect; PyMySQL is pure-python.
        return "mysql+pymysql://" + raw.split("://", 1)[1], "mysql"
    return None, "unsupported"


def get_engine():
    """One SQLAlchemy engine (connection pool) for the app, created on first use; None without a database."""
    global _engine
    url, _ = engine_url()
    if url and _engine is None:
        from sqlalchemy import create_engine
        _engine = create_engine(url, pool_pre_ping=True)
    return _engine


@app.get("/health")
def health():
    return "ok", 200, {"Content-Type": "text/plain; charset=utf-8"}


@app.get("/")
def index():
    return render_template("index.html", engine=engine_url()[1])


@app.get("/db-status")
def db_status():
    _, engine_name = engine_url()
    engine = get_engine()
    if engine is None:
        return jsonify(database=engine_name, connected=False)
    try:
        from sqlalchemy import text
        with engine.connect() as conn:
            conn.execute(text("SELECT 1"))
        return jsonify(database=engine_name, connected=True)
    except Exception as exc:  # never crash the endpoint on a DB error
        return jsonify(database=engine_name, connected=False, error=str(exc))
