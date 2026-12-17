"""Base DAO: all SQL work for a single table."""
from app.db import get_connection


class BaseDAO:
    TABLE = None
    PK = ("id",)          # primary key (may be composite)
    COLUMNS = ()          # columns that can be inserted/updated (without the autoincrement id)

    def find_all(self):
        with get_connection().cursor() as cur:
            cur.execute(f"SELECT * FROM `{self.TABLE}` ORDER BY {', '.join(self.PK)}")
            return cur.fetchall()

    def find_by_id(self, *key):
        where = " AND ".join(f"`{k}`=%s" for k in self.PK)
        with get_connection().cursor() as cur:
            cur.execute(f"SELECT * FROM `{self.TABLE}` WHERE {where}", key)
            return cur.fetchone()

    def insert(self, data):
        cols = [c for c in (*self.PK, *self.COLUMNS) if c in data]
        sql = (f"INSERT INTO `{self.TABLE}` ({', '.join('`'+c+'`' for c in cols)}) "
               f"VALUES ({', '.join(['%s'] * len(cols))})")
        conn = get_connection()
        with conn.cursor() as cur:
            cur.execute(sql, [data[c] for c in cols])
            new_id = cur.lastrowid
        conn.commit()
        return new_id

    def update(self, key, data):
        cols = [c for c in self.COLUMNS if c in data]
        if not cols:
            return 0
        where = " AND ".join(f"`{k}`=%s" for k in self.PK)
        sql = f"UPDATE `{self.TABLE}` SET {', '.join('`'+c+'`=%s' for c in cols)} WHERE {where}"
        conn = get_connection()
        with conn.cursor() as cur:
            cur.execute(sql, [data[c] for c in cols] + list(key))
            n = cur.rowcount
        conn.commit()
        return n

    def delete(self, *key):
        where = " AND ".join(f"`{k}`=%s" for k in self.PK)
        conn = get_connection()
        with conn.cursor() as cur:
            cur.execute(f"DELETE FROM `{self.TABLE}` WHERE {where}", key)
            n = cur.rowcount
        conn.commit()
        return n

    def query(self, sql, params=()):
        with get_connection().cursor() as cur:
            cur.execute(sql, params)
            return cur.fetchall()
