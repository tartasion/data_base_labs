"""Entity services. They hold custom logic beyond the plain CRUD."""
from collections import OrderedDict

from app.dao import entity_daos as d
from app.dto import dto
from app.errors import ValidationError
from app.services.base_service import BaseService


def _group(rows, key, name, item_id, item_name, items="items"):
    """Folds a flat JOIN result into "parent -> list of children"."""
    res = OrderedDict()
    for r in rows:
        node = res.setdefault(r[key], {key: r[key], name: r[name], items: []})
        if r[item_id] is not None:
            node[items].append({item_id: r[item_id], item_name: r[item_name]})
    return list(res.values())


class ProgramService(BaseService):
    def __init__(self):
        super().__init__(d.ProgramDAO(), dto.ProgramDTO, ("name", "degree_level", "duration_semesters"))

    def create(self, data):
        if not isinstance(data, dict):
            raise ValidationError("JSON object expected")
        if data.get("degree_level") not in ("BACHELOR", "MASTER"):
            raise ValidationError("degree_level must be BACHELOR or MASTER")
        return super().create(data)

    def subjects(self, program_id):
        self.get_one(program_id)
        return [dto.SubjectDTO.from_row(r).to_dict() for r in self.dao.subjects_of_program(program_id)]

    def groups(self, program_id):
        self.get_one(program_id)
        return [dto.StudentGroupDTO.from_row(r).to_dict() for r in self.dao.groups_of_program(program_id)]

    def all_with_subjects(self):
        return _group(self.dao.all_with_subjects(), "program_id", "program", "subject_id", "subject", "subjects")


class AcademicDegreeService(BaseService):
    def __init__(self):
        super().__init__(d.AcademicDegreeDAO(), dto.AcademicDegreeDTO, ("name",))


class LecturerService(BaseService):
    def __init__(self):
        super().__init__(d.LecturerDAO(), dto.LecturerDTO, ("first_name", "last_name", "degree_id", "email"))

    def subjects(self, lecturer_id):
        self.get_one(lecturer_id)
        return [dto.SubjectDTO.from_row(r).to_dict() for r in self.dao.subjects_of_lecturer(lecturer_id)]

    def all_with_subjects(self):
        return _group(self.dao.all_with_subjects(), "lecturer_id", "lecturer", "subject_id", "subject", "subjects")


class CompanyService(BaseService):
    def __init__(self):
        super().__init__(d.CompanyDAO(), dto.CompanyDTO, ("name",))


class GuestSpeakerService(BaseService):
    def __init__(self):
        super().__init__(d.GuestSpeakerDAO(), dto.GuestSpeakerDTO,
                         ("first_name", "last_name", "company_id", "job_title", "email"))


class SubjectService(BaseService):
    def __init__(self):
        super().__init__(d.SubjectDAO(), dto.SubjectDTO, ("program_id", "name", "credits", "semester"))

    def lecturers(self, subject_id):
        self.get_one(subject_id)
        return [dto.LecturerDTO.from_row(r).to_dict() for r in self.dao.lecturers_of_subject(subject_id)]

    def all_with_lecturers(self):
        return _group(self.dao.all_with_lecturers(), "subject_id", "subject", "lecturer_id", "lecturer", "lecturers")


class SubjectLecturerService(BaseService):
    def __init__(self):
        super().__init__(d.SubjectLecturerDAO(), dto.SubjectLecturerDTO, ("subject_id", "lecturer_id"))


class StudentGroupService(BaseService):
    def __init__(self):
        super().__init__(d.StudentGroupDAO(), dto.StudentGroupDTO, ("program_id", "name", "start_year"))

    def students(self, group_id):
        self.get_one(group_id)
        return [dto.StudentDTO.from_row(r).to_dict() for r in self.dao.students_of_group(group_id)]


class StudentService(BaseService):
    def __init__(self):
        super().__init__(d.StudentDAO(), dto.StudentDTO, ("group_id", "first_name", "last_name", "email"))


class LessonService(BaseService):
    def __init__(self):
        super().__init__(d.LessonDAO(), dto.LessonDTO, ("group_id", "lesson_date", "topic"))


class ReviewService(BaseService):
    def __init__(self):
        super().__init__(d.ReviewDAO(), dto.ReviewDTO, ("lesson_id", "student_id", "rating", "created_at"))

    def create(self, data):
        r = data.get("rating") if isinstance(data, dict) else None
        if not isinstance(r, int) or not 1 <= r <= 5:
            raise ValidationError("rating must be an integer 1..5")
        return super().create(data)
