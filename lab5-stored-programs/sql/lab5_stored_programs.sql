-- Stored programs in MySQL: triggers, procedures, a function and a cursor (feedback_db)
-- Author: Artem Trush
-- Prerequisite: feedback_db.sql has been run. The script can be run many times.
USE feedback_db;
SET NAMES utf8mb4;

-- ============ 0. Cleanup (for re-runs) ============
DROP TRIGGER IF EXISTS trg_pub_bi;
DROP TRIGGER IF EXISTS trg_pub_bu;
DROP TRIGGER IF EXISTS trg_lecturers_ad;
DROP TRIGGER IF EXISTS trg_lecturers_au_log;
DROP TRIGGER IF EXISTS trg_programs_name_bi;
DROP TRIGGER IF EXISTS trg_programs_name_bu;
DROP TRIGGER IF EXISTS trg_degrees_no_delete;
DROP PROCEDURE IF EXISTS sp_add_program;
DROP PROCEDURE IF EXISTS sp_assign_lecturer_to_subject;
DROP PROCEDURE IF EXISTS sp_insert_nonames;
DROP PROCEDURE IF EXISTS sp_rating_stat;
DROP PROCEDURE IF EXISTS sp_split_companies_random;
DROP FUNCTION  IF EXISTS fn_rating_stat;
DROP TABLE IF EXISTS lecturer_publications;
DROP TABLE IF EXISTS lecturers_log;

-- ============ 1. New table with a 1:M relation WITHOUT a physical FOREIGN KEY ============
-- One lecturer (lecturers) - many publications (lecturer_publications).
-- Integrity is enforced by triggers.
CREATE TABLE lecturer_publications (
    id INT AUTO_INCREMENT PRIMARY KEY,
    lecturer_id INT NOT NULL,
    title VARCHAR(200) NOT NULL,
    pub_year SMALLINT NOT NULL,
    KEY idx_pub_lecturer (lecturer_id)
) ENGINE=InnoDB;

DELIMITER $$
-- Insert: the lecturer must exist
CREATE TRIGGER trg_pub_bi BEFORE INSERT ON lecturer_publications
FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM lecturers WHERE id = NEW.lecturer_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lecturer does not exist (lecturer_publications.lecturer_id)';
    END IF;
END$$

-- Changing the reference: the new lecturer must exist
CREATE TRIGGER trg_pub_bu BEFORE UPDATE ON lecturer_publications
FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM lecturers WHERE id = NEW.lecturer_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lecturer does not exist (lecturer_publications.lecturer_id)';
    END IF;
END$$

-- Deleting a lecturer: cascade-delete their publications (like ON DELETE CASCADE)
CREATE TRIGGER trg_lecturers_ad AFTER DELETE ON lecturers
FOR EACH ROW
BEGIN
    DELETE FROM lecturer_publications WHERE lecturer_id = OLD.id;
END$$
DELIMITER ;

INSERT INTO lecturer_publications (lecturer_id, title, pub_year) VALUES
 (1, 'Gradient boosting in education analytics', 2022),
 (1, 'Feature engineering for student feedback', 2023),
 (2, 'Bayesian methods for course evaluation', 2021),
 (3, 'Interactive dashboards for learning data', 2023),
 (4, 'Complexity of graph algorithms', 2020),
 (5, 'Scheduling in real-time operating systems', 2019),
 (6, 'Transformers for educational text', 2024),
 (6, 'Few-shot learning in practice', 2022),
 (7, 'Language models for Ukrainian', 2023),
 (8, 'Secure protocols for IoT', 2021),
 (9, 'Post-quantum cryptography overview', 2024),
 (10, 'Microservices migration case study', 2022);

-- ============ 2. Stored procedures and functions ============
DELIMITER $$

-- 2a. Parameterized insert: new program (returns the id through an OUT parameter)
CREATE PROCEDURE sp_add_program(IN p_name VARCHAR(80), IN p_level VARCHAR(10),
                                IN p_semesters TINYINT UNSIGNED, OUT p_id INT)
BEGIN
    INSERT INTO programs (name, degree_level, duration_semesters)
    VALUES (p_name, p_level, p_semesters);
    SET p_id = LAST_INSERT_ID();
END$$

-- 2b. M:M link by real values: lecturer (last name, first name) + subject name -> subject_lecturers
CREATE PROCEDURE sp_assign_lecturer_to_subject(IN p_last_name VARCHAR(50), IN p_first_name VARCHAR(50),
                                               IN p_subject VARCHAR(100))
BEGIN
    DECLARE v_lecturer INT;
    DECLARE v_subject INT;
    DECLARE v_cnt INT;

    SELECT COUNT(*) INTO v_cnt FROM lecturers WHERE last_name = p_last_name AND first_name = p_first_name;
    IF v_cnt <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lecturer not found (or not unique)';
    END IF;
    SELECT id INTO v_lecturer FROM lecturers WHERE last_name = p_last_name AND first_name = p_first_name;

    SELECT COUNT(*) INTO v_cnt FROM subjects WHERE name = p_subject;
    IF v_cnt <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Subject not found (or not unique)';
    END IF;
    SELECT id INTO v_subject FROM subjects WHERE name = p_subject;

    INSERT INTO subject_lecturers (subject_id, lecturer_id) VALUES (v_subject, v_lecturer);
END$$

-- 2c. Batch insert of 10 rows named Noname<N> (numbering continues)
CREATE PROCEDURE sp_insert_nonames()
BEGIN
    DECLARE v_start INT;
    DECLARE i INT DEFAULT 0;

    SELECT COALESCE(MAX(CAST(SUBSTRING(name, 7) AS UNSIGNED)), 0) INTO v_start
      FROM companies WHERE name REGEXP '^Noname[0-9]+$';

    WHILE i < 10 DO
        SET i = i + 1;
        INSERT INTO companies (name) VALUES (CONCAT('Noname', v_start + i));
    END WHILE;

    SELECT CONCAT('Noname', v_start + 1) AS first_inserted, CONCAT('Noname', v_start + 10) AS last_inserted;
END$$

-- 2d. User function: MAX / MIN / SUM / AVG over reviews.rating
-- (dynamic SQL is not allowed in MySQL functions, so the table and column are fixed)
CREATE FUNCTION fn_rating_stat(p_stat VARCHAR(3)) RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE v DECIMAL(10,2);
    CASE UPPER(p_stat)
        WHEN 'MAX' THEN SELECT MAX(rating) INTO v FROM reviews;
        WHEN 'MIN' THEN SELECT MIN(rating) INTO v FROM reviews;
        WHEN 'SUM' THEN SELECT SUM(rating) INTO v FROM reviews;
        WHEN 'AVG' THEN SELECT AVG(rating) INTO v FROM reviews;
        ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown statistic: use MAX, MIN, SUM or AVG';
    END CASE;
    RETURN v;
END$$

-- Procedure that calls the function in a SELECT
CREATE PROCEDURE sp_rating_stat(IN p_stat VARCHAR(3))
BEGIN
    SELECT UPPER(p_stat) AS stat, fn_rating_stat(p_stat) AS value;
END$$

-- 2e (i). Cursor procedure: creates 2 tables companies_a_<stamp> and companies_b_<stamp>
-- with the structure of companies and randomly distributes the rows of companies between them.
CREATE PROCEDURE sp_split_companies_random()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_id INT;
    DECLARE v_ts VARCHAR(30);
    DECLARE v_a VARCHAR(80);
    DECLARE v_b VARCHAR(80);
    DECLARE cur CURSOR FOR SELECT id FROM companies ORDER BY id;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    SET v_ts = DATE_FORMAT(NOW(6), '%Y%m%d_%H%i%s_%f');
    SET v_a = CONCAT('companies_a_', v_ts);
    SET v_b = CONCAT('companies_b_', v_ts);

    SET @sql = CONCAT('CREATE TABLE `', v_a, '` LIKE companies');
    PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;
    SET @sql = CONCAT('CREATE TABLE `', v_b, '` LIKE companies');
    PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;

    OPEN cur;
    read_loop: LOOP
        FETCH cur INTO v_id;
        IF v_done = 1 THEN LEAVE read_loop; END IF;
        IF RAND() < 0.5 THEN
            SET @sql = CONCAT('INSERT INTO `', v_a, '` SELECT * FROM companies WHERE id = ', v_id);
        ELSE
            SET @sql = CONCAT('INSERT INTO `', v_b, '` SELECT * FROM companies WHERE id = ', v_id);
        END IF;
        PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;
    END LOOP;
    CLOSE cur;

    SET @sql = CONCAT('SELECT COUNT(*) INTO @cnt_a FROM `', v_a, '`');
    PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;
    SET @sql = CONCAT('SELECT COUNT(*) INTO @cnt_b FROM `', v_b, '`');
    PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;

    SELECT v_a AS table_a, @cnt_a AS rows_a, v_b AS table_b, @cnt_b AS rows_b;
END$$
DELIMITER ;

-- ============ 3. Three custom triggers ============
-- (a) a program name must not end with two zeros
-- (c) deleting rows from the academic_degrees lookup table is forbidden
-- (g) change log: table lecturers_log, a timestamped record when lecturers data changes
CREATE TABLE lecturers_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    lecturer_id INT NOT NULL,
    old_last_name VARCHAR(50), new_last_name VARCHAR(50),
    old_email VARCHAR(100), new_email VARCHAR(100),
    old_degree_id INT, new_degree_id INT,
    changed_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6)
) ENGINE=InnoDB;

DELIMITER $$
CREATE TRIGGER trg_programs_name_bi BEFORE INSERT ON programs
FOR EACH ROW
BEGIN
    IF NEW.name LIKE '%00' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Program name must not end with two zeros';
    END IF;
END$$

CREATE TRIGGER trg_programs_name_bu BEFORE UPDATE ON programs
FOR EACH ROW
BEGIN
    IF NEW.name LIKE '%00' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Program name must not end with two zeros';
    END IF;
END$$

CREATE TRIGGER trg_degrees_no_delete BEFORE DELETE ON academic_degrees
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Deleting rows from academic_degrees is forbidden';
END$$

CREATE TRIGGER trg_lecturers_au_log AFTER UPDATE ON lecturers
FOR EACH ROW
BEGIN
    INSERT INTO lecturers_log (lecturer_id, old_last_name, new_last_name, old_email, new_email, old_degree_id, new_degree_id)
    VALUES (OLD.id, OLD.last_name, NEW.last_name, OLD.email, NEW.email, OLD.degree_id, NEW.degree_id);
END$$
DELIMITER ;
