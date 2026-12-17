USE feedback_db;
SET NAMES utf8mb4;
-- 1. Triggers for the 1:M relation without FK
INSERT INTO lecturer_publications (lecturer_id, title, pub_year) VALUES (999, 'Orphan', 2024);
UPDATE lecturer_publications SET lecturer_id = 999 WHERE id = 1;
-- 2a
CALL sp_add_program('Data Engineering', 'MASTER', 4, @new_id); SELECT @new_id AS new_program_id;
-- 2b
CALL sp_assign_lecturer_to_subject('Коваль', 'Ірина', 'Data Visualization');
SELECT l.last_name, s.name FROM subject_lecturers sl JOIN lecturers l ON l.id=sl.lecturer_id JOIN subjects s ON s.id=sl.subject_id WHERE l.last_name='Коваль';
CALL sp_assign_lecturer_to_subject('Невідомий', 'Іван', 'Data Visualization');
-- 2c
CALL sp_insert_nonames(); CALL sp_insert_nonames();
SELECT id, name FROM companies WHERE name LIKE 'Noname%' ORDER BY id;
-- 2d
SELECT fn_rating_stat('MAX') mx, fn_rating_stat('MIN') mn, fn_rating_stat('SUM') sm, fn_rating_stat('AVG') av;
CALL sp_rating_stat('AVG');
CALL sp_rating_stat('XXX');
-- 2e
CALL sp_split_companies_random();
CALL sp_split_companies_random();
SELECT table_name FROM information_schema.tables WHERE table_schema='feedback_db' AND table_name LIKE 'companies\_%' ORDER BY 1;
-- 3
INSERT INTO programs (name, degree_level, duration_semesters) VALUES ('Test100', 'MASTER', 3);
UPDATE programs SET name = 'Robotics 00' WHERE id = 8;
DELETE FROM academic_degrees WHERE id = 10;
UPDATE lecturers SET email = 'new.lecturer1@lpnu.example' WHERE id = 1;
SELECT lecturer_id, old_email, new_email, changed_at FROM lecturers_log;
-- publications cascade
SELECT COUNT(*) AS publications_before FROM lecturer_publications WHERE lecturer_id = 12;
