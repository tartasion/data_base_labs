"""DAO for every table of feedback_db + queries for M:1 and M:M relations."""
from app.dao.base_dao import BaseDAO


class ProgramDAO(BaseDAO):
    TABLE = "programs"
    COLUMNS = ("name", "degree_level", "duration_semesters")

    def subjects_of_program(self, program_id):          # M:1 -> subjects of a program
        return self.query("SELECT * FROM subjects WHERE program_id=%s ORDER BY semester, name", (program_id,))

    def groups_of_program(self, program_id):
        return self.query("SELECT * FROM student_groups WHERE program_id=%s ORDER BY name", (program_id,))

    def all_with_subjects(self):                         # every program with its subjects
        return self.query("""SELECT p.id AS program_id, p.name AS program, s.id AS subject_id, s.name AS subject
                             FROM programs p LEFT JOIN subjects s ON s.program_id = p.id
                             ORDER BY p.id, s.semester, s.name""")


class AcademicDegreeDAO(BaseDAO):
    TABLE = "academic_degrees"
    COLUMNS = ("name",)


class LecturerDAO(BaseDAO):
    TABLE = "lecturers"
    COLUMNS = ("first_name", "last_name", "degree_id", "email")

    def subjects_of_lecturer(self, lecturer_id):         # M:M via subject_lecturers
        return self.query("""SELECT s.* FROM subjects s JOIN subject_lecturers sl ON sl.subject_id = s.id
                             WHERE sl.lecturer_id=%s ORDER BY s.name""", (lecturer_id,))

    def all_with_subjects(self):                         # every lecturer with all their subjects
        return self.query("""SELECT l.id AS lecturer_id, CONCAT(l.last_name, ' ', l.first_name) AS lecturer,
                                    s.id AS subject_id, s.name AS subject
                             FROM lecturers l
                             LEFT JOIN subject_lecturers sl ON sl.lecturer_id = l.id
                             LEFT JOIN subjects s ON s.id = sl.subject_id
                             ORDER BY l.id, s.name""")


class CompanyDAO(BaseDAO):
    TABLE = "companies"
    COLUMNS = ("name",)


class GuestSpeakerDAO(BaseDAO):
    TABLE = "guest_speakers"
    COLUMNS = ("first_name", "last_name", "company_id", "job_title", "email")


class SubjectDAO(BaseDAO):
    TABLE = "subjects"
    COLUMNS = ("program_id", "name", "credits", "semester")

    def lecturers_of_subject(self, subject_id):          # M:M, the other direction
        return self.query("""SELECT l.* FROM lecturers l JOIN subject_lecturers sl ON sl.lecturer_id = l.id
                             WHERE sl.subject_id=%s ORDER BY l.last_name""", (subject_id,))

    def all_with_lecturers(self):                        # every subject with all its lecturers
        return self.query("""SELECT s.id AS subject_id, s.name AS subject,
                                    l.id AS lecturer_id, CONCAT(l.last_name, ' ', l.first_name) AS lecturer
                             FROM subjects s
                             LEFT JOIN subject_lecturers sl ON sl.subject_id = s.id
                             LEFT JOIN lecturers l ON l.id = sl.lecturer_id
                             ORDER BY s.id, l.last_name""")


class SubjectLecturerDAO(BaseDAO):
    TABLE = "subject_lecturers"
    PK = ("subject_id", "lecturer_id")
    COLUMNS = ()


class StudentGroupDAO(BaseDAO):
    TABLE = "student_groups"
    COLUMNS = ("program_id", "name", "start_year")

    def students_of_group(self, group_id):               # M:1 -> students of a group
        return self.query("SELECT * FROM students WHERE group_id=%s ORDER BY last_name", (group_id,))


class StudentDAO(BaseDAO):
    TABLE = "students"
    COLUMNS = ("group_id", "first_name", "last_name", "email")


class LessonDAO(BaseDAO):
    TABLE = "lessons"
    COLUMNS = ("group_id", "subject_id", "lecturer_id", "speaker_id", "lesson_date", "topic")


class ReviewDAO(BaseDAO):
    TABLE = "reviews"
    COLUMNS = ("lesson_id", "student_id", "rating", "comment", "created_at")

    def reviews_of_lesson(self, lesson_id):
        return self.query("SELECT * FROM reviews WHERE lesson_id=%s ORDER BY id", (lesson_id,))
