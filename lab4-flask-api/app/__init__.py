"""Flask application factory: wires controllers -> services -> dao -> MySQL."""
import os
from flask import Flask, jsonify

from config import Config
from app.db import close_connection
from app.errors import register_error_handlers
from app.services import entity_services as s
from app.controllers.crud import make_crud_blueprint
from app.controllers.relations import make_relations_blueprint


def create_app():
    app = Flask(__name__)
    app.json.ensure_ascii = False            # keep Cyrillic readable in responses
    app.config.from_object(Config)
    app.teardown_appcontext(close_connection)
    register_error_handlers(app)

    programs, degrees, lecturers = s.ProgramService(), s.AcademicDegreeService(), s.LecturerService()
    companies, speakers, subjects = s.CompanyService(), s.GuestSpeakerService(), s.SubjectService()
    sub_lec, groups, students = s.SubjectLecturerService(), s.StudentGroupService(), s.StudentService()
    lessons, reviews = s.LessonService(), s.ReviewService()

    # register relations first so /programs/subjects does not clash with other routes
    app.register_blueprint(make_relations_blueprint(programs, lecturers, subjects, groups))
    for name, url, svc, keys in (
        ("programs", "programs", programs, ("id",)),
        ("degrees", "academic-degrees", degrees, ("id",)),
        ("lecturers", "lecturers", lecturers, ("id",)),
        ("companies", "companies", companies, ("id",)),
        ("speakers", "guest-speakers", speakers, ("id",)),
        ("subjects", "subjects", subjects, ("id",)),
        ("subject_lecturers", "subject-lecturers", sub_lec, ("subject_id", "lecturer_id")),
        ("groups", "student-groups", groups, ("id",)),
        ("students", "students", students, ("id",)),
        ("lessons", "lessons", lessons, ("id",)),
        ("reviews", "reviews", reviews, ("id",)),
    ):
        app.register_blueprint(make_crud_blueprint(name, url, svc, keys))

    # Lab 5: stored procedure calls (registered only if the module exists)
    try:
        from app.controllers.procedures import make_procedures_blueprint
        app.register_blueprint(make_procedures_blueprint())
    except ImportError:
        pass

    @app.get("/")
    def index():
        return jsonify(service="feedback_db REST API", status="ok")

    return app
