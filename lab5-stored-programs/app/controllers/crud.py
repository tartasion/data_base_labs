"""Factory of REST controllers for CRUD (GET/POST/PUT/DELETE) of one entity."""
from flask import Blueprint, jsonify, request


def make_crud_blueprint(name, url, service, key_names=("id",)):
    bp = Blueprint(name, __name__, url_prefix=f"/api/{url}")
    key_path = "/".join(f"<int:{k}>" for k in key_names)

    @bp.get("")
    def list_all():
        return jsonify(service.get_all())

    @bp.get(f"/{key_path}")
    def get_one(**key):
        return jsonify(service.get_one(*[key[k] for k in key_names]))

    @bp.post("")
    def create():
        return jsonify(service.create(request.get_json(silent=True))), 201

    @bp.put(f"/{key_path}")
    def update(**key):
        return jsonify(service.update([key[k] for k in key_names], request.get_json(silent=True)))

    @bp.delete(f"/{key_path}")
    def delete(**key):
        service.delete(*[key[k] for k in key_names])
        return "", 204

    # unique endpoint names for different blueprints
    return bp
