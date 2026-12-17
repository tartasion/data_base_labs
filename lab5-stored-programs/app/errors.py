"""Custom exceptions and how they map to HTTP responses."""
import pymysql
from flask import jsonify


class NotFoundError(Exception):
    pass


class ValidationError(Exception):
    pass


def register_error_handlers(app):
    @app.errorhandler(NotFoundError)
    def _not_found(e):
        return jsonify(error=str(e)), 404

    @app.errorhandler(ValidationError)
    def _validation(e):
        return jsonify(error=str(e)), 400

    @app.errorhandler(pymysql.err.IntegrityError)
    def _integrity(e):  # duplicate key, FK/CHECK violation
        return jsonify(error=e.args[1]), 409

    @app.errorhandler(pymysql.err.OperationalError)
    def _operational(e):  # SIGNAL from triggers/procedures (code 1644) and CHECK (3819)
        code = e.args[0]
        return jsonify(error=e.args[1]), (400 if code in (1644, 3819) else 500)

    @app.errorhandler(pymysql.err.DataError)
    def _data(e):
        return jsonify(error=e.args[1]), 400
