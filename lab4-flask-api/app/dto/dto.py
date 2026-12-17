"""DTO objects: what the controllers return (instead of raw DB rows)."""
from dataclasses import dataclass, asdict, fields
from datetime import date, datetime
from decimal import Decimal


class BaseDTO:
    @classmethod
    def from_row(cls, row):
        return cls(**{f.name: row.get(f.name) for f in fields(cls)})

    def to_dict(self):
        out = {}
        for k, v in asdict(self).items():
            if isinstance(v, (datetime, date)):
                v = v.isoformat(sep=" ") if isinstance(v, datetime) else v.isoformat()
            elif isinstance(v, Decimal):
                v = float(v)
            out[k] = v
        return out


@dataclass
class ProgramDTO(BaseDTO):
    id: int; name: str; degree_level: str; duration_semesters: int


@dataclass
class AcademicDegreeDTO(BaseDTO):
    id: int; name: str


@dataclass
class LecturerDTO(BaseDTO):
    id: int; first_name: str; last_name: str; degree_id: int; email: str


@dataclass
class CompanyDTO(BaseDTO):
    id: int; name: str


@dataclass
class GuestSpeakerDTO(BaseDTO):
    id: int; first_name: str; last_name: str; company_id: int; job_title: str; email: str


@dataclass
class SubjectDTO(BaseDTO):
    id: int; program_id: int; name: str; credits: int; semester: int


@dataclass
class SubjectLecturerDTO(BaseDTO):
    subject_id: int; lecturer_id: int


@dataclass
class StudentGroupDTO(BaseDTO):
    id: int; program_id: int; name: str; start_year: int


@dataclass
class StudentDTO(BaseDTO):
    id: int; group_id: int; first_name: str; last_name: str; email: str


@dataclass
class LessonDTO(BaseDTO):
    id: int; group_id: int; subject_id: int; lecturer_id: int; speaker_id: int; lesson_date: date; topic: str


@dataclass
class ReviewDTO(BaseDTO):
    id: int; lesson_id: int; student_id: int; rating: int; comment: str; created_at: datetime
