"""Lab 5: controllers that call MySQL stored procedures (+ CRUD for the new table)."""
from flask import Blueprint, jsonify, request

from app.controllers.crud import make_crud_blueprint
from app.dao.base_dao import BaseDAO
from app.db import get_connection
from app.dto.dto import BaseDTO
from app.errors import ValidationError
from app.services.base_service import BaseService

from dataclasses import dataclass


# ---------- new table lecturer_publications (1:M without FK, integrity via triggers) ----------
@dataclass
class PublicationDTO(BaseDTO):
    id: int; lecturer_id: int; title: str; pub_year: int


class PublicationDAO(BaseDAO):
    TABLE = "lecturer_publications"
    COLUMNS = ("lecturer_id", "title", "pub_year")


class PublicationService(BaseService):
    def __init__(self):
        super().__init__(PublicationDAO(), PublicationDTO, ("lecturer_id", "title", "pub_year"))


# ---------- DAO for stored procedures ----------
class ProcedureDAO:
    @staticmethod
    def call(sql, params=()):
        """Runs a CALL, returns rows of the first result set and drains the rest."""
        conn = get_connection()
        with conn.cursor() as cur:
            cur.execute(sql, params)
            rows = cur.fetchall()
            while cur.nextset():
                pass
        conn.commit()
        return rows

    def add_program(self, name, level, semesters):
        conn = get_connection()
        with conn.cursor() as cur:
            cur.execute("CALL sp_add_program(%s, %s, %s, @new_id)", (name, level, semesters))
            cur.execute("SELECT @new_id AS id")
            new_id = cur.fetchone()["id"]
        conn.commit()
        return new_id


class ProcedureService:
    def __init__(self):
        self.dao = ProcedureDAO()

    def add_program(self, d):
        for f in ("name", "degree_level", "duration_semesters"):
            if d.get(f) in (None, ""):
                raise ValidationError(f"Missing required field: {f}")
        return {"program_id": self.dao.add_program(d["name"], d["degree_level"], d["duration_semesters"])}

    def assign_lecturer(self, d):
        for f in ("last_name", "first_name", "subject"):
            if not d.get(f):
                raise ValidationError(f"Missing required field: {f}")
        self.dao.call("CALL sp_assign_lecturer_to_subject(%s, %s, %s)", (d["last_name"], d["first_name"], d["subject"]))
        return {"status": "assigned", **{k: d[k] for k in ("last_name", "first_name", "subject")}}

    def insert_nonames(self):
        return self.dao.call("CALL sp_insert_nonames()")[0]

    def rating_stat(self, stat):
        if not stat:
            raise ValidationError("Query parameter 'stat' is required (MAX, MIN, SUM, AVG)")
        row = self.dao.call("CALL sp_rating_stat(%s)", (stat,))[0]
        row["value"] = float(row["value"])
        return row

    def split_companies(self):
        return self.dao.call("CALL sp_split_companies_random()")[0]


def make_procedures_blueprint():
    svc = ProcedureService()
    bp = Blueprint("procedures", __name__, url_prefix="/api/procedures")

    @bp.post("/add-program")
    def add_program():
        return jsonify(svc.add_program(request.get_json(silent=True) or {})), 201

    @bp.post("/assign-lecturer")
    def assign_lecturer():
        return jsonify(svc.assign_lecturer(request.get_json(silent=True) or {})), 201

    @bp.post("/insert-nonames")
    def insert_nonames():
        return jsonify(svc.insert_nonames()), 201

    @bp.get("/rating-stat")
    def rating_stat():
        return jsonify(svc.rating_stat(request.args.get("stat")))

    @bp.post("/split-companies")
    def split_companies():
        return jsonify(svc.split_companies()), 201

    root = Blueprint("publications_root", __name__)
    root.register_blueprint(make_crud_blueprint("publications", "lecturer-publications", PublicationService()))
    return _merge(bp, root)


def _merge(bp, root):
    """Returns one blueprint containing both the procedures and the publications CRUD."""
    outer = Blueprint("lab5", __name__)
    outer.register_blueprint(bp)
    outer.register_blueprint(root)
    return outer
