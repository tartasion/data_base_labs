"""MySQL connection: one connection per request (stored in flask.g)."""
import pymysql
from flask import g, current_app


def get_connection():
    if "db" not in g:
        cfg = current_app.config
        g.db = pymysql.connect(
            host=cfg["DB_HOST"], port=cfg["DB_PORT"], user=cfg["DB_USER"],
            password=cfg["DB_PASSWORD"], database=cfg["DB_NAME"],
            charset="utf8mb4", cursorclass=pymysql.cursors.DictCursor, autocommit=False,
        )
    return g.db


def close_connection(_exc=None):
    db = g.pop("db", None)
    if db is not None:
        db.close()
