"""Base service: business logic (validation, 404) on top of the DAO, returns DTOs."""
from app.errors import NotFoundError, ValidationError


class BaseService:
    def __init__(self, dao, dto_cls, required=()):
        self.dao, self.dto_cls, self.required = dao, dto_cls, required

    def _dto(self, row):
        return self.dto_cls.from_row(row).to_dict()

    def get_all(self):
        return [self._dto(r) for r in self.dao.find_all()]

    def get_one(self, *key):
        row = self.dao.find_by_id(*key)
        if row is None:
            raise NotFoundError(f"{self.dao.TABLE}: record {key} not found")
        return self._dto(row)

    def create(self, data):
        if not isinstance(data, dict):
            raise ValidationError("JSON object expected")
        missing = [f for f in self.required if data.get(f) in (None, "")]
        if missing:
            raise ValidationError(f"Missing required fields: {', '.join(missing)}")
        new_id = self.dao.insert(data)
        key = [data[k] for k in self.dao.PK] if len(self.dao.PK) > 1 else [new_id]
        return self.get_one(*key)

    def update(self, key, data):
        if not isinstance(data, dict) or not data:
            raise ValidationError("Non-empty JSON object expected")
        self.get_one(*key)
        self.dao.update(key, data)
        return self.get_one(*key)

    def delete(self, *key):
        if self.dao.delete(*key) == 0:
            raise NotFoundError(f"{self.dao.TABLE}: record {key} not found")
