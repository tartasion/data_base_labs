"""Relation controllers: M:1 (program -> subjects, group -> students) and M:M (lecturer <-> subject)."""
from flask import Blueprint, jsonify


def make_relations_blueprint(programs, lecturers, subjects, groups):
    bp = Blueprint("relations", __name__, url_prefix="/api")

    # ---- M:1 ----
    @bp.get("/programs/subjects")            # every program with its subjects
    def programs_with_subjects():
        return jsonify(programs.all_with_subjects())

    @bp.get("/programs/<int:pid>/subjects")
    def program_subjects(pid):
        return jsonify(programs.subjects(pid))

    @bp.get("/programs/<int:pid>/groups")
    def program_groups(pid):
        return jsonify(programs.groups(pid))

    @bp.get("/student-groups/<int:gid>/students")
    def group_students(gid):
        return jsonify(groups.students(gid))

    # ---- M:M (through subject_lecturers) ----
    @bp.get("/lecturers/subjects")           # every lecturer with all their subjects
    def lecturers_with_subjects():
        return jsonify(lecturers.all_with_subjects())

    @bp.get("/lecturers/<int:lid>/subjects")
    def lecturer_subjects(lid):
        return jsonify(lecturers.subjects(lid))

    @bp.get("/subjects/lecturers")           # every subject with all its lecturers
    def subjects_with_lecturers():
        return jsonify(subjects.all_with_lecturers())

    @bp.get("/subjects/<int:sid>/lecturers")
    def subject_lecturers(sid):
        return jsonify(subjects.lecturers(sid))

    return bp
