# feedback_db: REST API and stored programs (Flask + MySQL)

REST back-end for a lecturer / lesson feedback database. Layered architecture:

```
client -> controllers (HTTP, JSON) -> services (validation, logic) -> dao (SQL) -> MySQL
                                  \-> dto (what is returned to the client)
```

## Project layout
- `app/controllers/crud.py` - generic CRUD controller (GET, POST, PUT, DELETE) for every table
- `app/controllers/relations.py` - M:1 and M:M endpoints
- `app/controllers/procedures.py` - endpoints that call stored procedures
- `app/services/` - services (validation, 404 handling)
- `app/dao/` - DAO classes with SQL
- `app/dto/` - DTO classes
- `sql/feedback_db.sql` - database schema and seed data
- `sql/lab5_stored_programs.sql` - triggers, procedures, function, cursor
- `sql/lab5_demo.sql` - demo calls for the stored programs
- `postman/` - Postman collection

## Run (Ubuntu)
```bash
sudo mysql < sql/feedback_db.sql
sudo mysql < sql/lab5_stored_programs.sql
sudo mysql -e "CREATE USER IF NOT EXISTS 'student'@'localhost' IDENTIFIED BY 'NewPass123'; \
               CREATE USER IF NOT EXISTS 'student'@'127.0.0.1' IDENTIFIED BY 'NewPass123'; \
               GRANT ALL ON feedback_db.* TO 'student'@'localhost'; \
               GRANT ALL ON feedback_db.* TO 'student'@'127.0.0.1';"
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
python run.py          # http://127.0.0.1:5000
```
Connection settings can be overridden with `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME`.

## Endpoints
| Method | URL | Description |
|---|---|---|
| GET / POST | `/api/{table}` | list / create |
| GET / PUT / DELETE | `/api/{table}/{id}` | read / update / delete one record |
| GET | `/api/programs/subjects` | M:1: every program with its subjects |
| GET | `/api/student-groups/{id}/students` | M:1: students of a group |
| GET | `/api/lecturers/subjects` | M:M: every lecturer with their subjects |
| GET | `/api/subjects/lecturers` | M:M: every subject with its lecturers |

Tables: programs, academic-degrees, lecturers, companies, guest-speakers, subjects, subject-lecturers (composite key `/{subject_id}/{lecturer_id}`), student-groups, students, lessons, reviews.

## Quick check
```bash
curl -i http://127.0.0.1:5000/api/programs
curl -i -X POST http://127.0.0.1:5000/api/programs -H "Content-Type: application/json" \
     -d '{"name":"Cloud Computing","degree_level":"MASTER","duration_semesters":3}'
```

## Stored procedures API
| Method | URL | Calls |
|---|---|---|
| POST | `/api/procedures/add-program` | `sp_add_program` |
| POST | `/api/procedures/assign-lecturer` | `sp_assign_lecturer_to_subject` |
| POST | `/api/procedures/insert-nonames` | `sp_insert_nonames` |
| GET | `/api/procedures/rating-stat?stat=AVG` | `sp_rating_stat` / `fn_rating_stat` |
| POST | `/api/procedures/split-companies` | `sp_split_companies_random` (cursor) |
| GET / POST | `/api/lecturer-publications` | CRUD of the table whose integrity is enforced by triggers |
