-- Лабораторні роботи №1-3. Варіант 53: «Збір фідбеків про лекторів/лекції»
-- Виконав: Труш Артем Володимирович
-- СУБД: MySQL 8.0. Сценарій можна запускати багато разів поспіль.

CREATE DATABASE IF NOT EXISTS feedback_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE feedback_db;
SET NAMES utf8mb4;

-- Видалення об'єктів у порядку, зворотному до залежностей
DROP TABLE IF EXISTS reviews;
DROP TABLE IF EXISTS lessons;
DROP TABLE IF EXISTS students;
DROP TABLE IF EXISTS student_groups;
DROP TABLE IF EXISTS subject_lecturers;
DROP TABLE IF EXISTS subjects;
DROP TABLE IF EXISTS guest_speakers;
DROP TABLE IF EXISTS companies;
DROP TABLE IF EXISTS lecturers;
DROP TABLE IF EXISTS academic_degrees;
DROP TABLE IF EXISTS programs;

CREATE TABLE programs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(80) NOT NULL UNIQUE,
    degree_level ENUM('BACHELOR','MASTER') NOT NULL,
    duration_semesters TINYINT UNSIGNED NOT NULL,
    CHECK (duration_semesters > 0)
) ENGINE=InnoDB;

CREATE TABLE academic_degrees (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE lecturers (
    id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    degree_id INT NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    FOREIGN KEY (degree_id) REFERENCES academic_degrees(id) ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE companies (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE guest_speakers (
    id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    company_id INT NOT NULL,
    job_title VARCHAR(80) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    FOREIGN KEY (company_id) REFERENCES companies(id) ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE subjects (
    id INT AUTO_INCREMENT PRIMARY KEY,
    program_id INT NOT NULL,
    name VARCHAR(100) NOT NULL,
    credits TINYINT UNSIGNED NOT NULL,
    semester TINYINT UNSIGNED NOT NULL,
    UNIQUE KEY uq_program_subject (program_id, name),
    CHECK (credits > 0),
    FOREIGN KEY (program_id) REFERENCES programs(id) ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Лектор веде предмет (M:N)
CREATE TABLE subject_lecturers (
    subject_id INT NOT NULL,
    lecturer_id INT NOT NULL,
    PRIMARY KEY (subject_id, lecturer_id),
    FOREIGN KEY (subject_id) REFERENCES subjects(id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (lecturer_id) REFERENCES lecturers(id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE student_groups (
    id INT AUTO_INCREMENT PRIMARY KEY,
    program_id INT NOT NULL,
    name VARCHAR(20) NOT NULL UNIQUE,
    start_year SMALLINT NOT NULL,
    FOREIGN KEY (program_id) REFERENCES programs(id) ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE students (
    id INT AUTO_INCREMENT PRIMARY KEY,
    group_id INT NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    FOREIGN KEY (group_id) REFERENCES student_groups(id) ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Заняття: або лектор у межах предмета, або запрошений доповідач
-- (доповідач може прийти і без прив'язки до предмета: subject_id IS NULL)
CREATE TABLE lessons (
    id INT AUTO_INCREMENT PRIMARY KEY,
    group_id INT NOT NULL,
    subject_id INT NULL,
    lecturer_id INT NULL,
    speaker_id INT NULL,
    lesson_date DATE NOT NULL,
    topic VARCHAR(150) NOT NULL,
    CHECK (lecturer_id IS NOT NULL OR speaker_id IS NOT NULL),
    CHECK (lecturer_id IS NULL OR subject_id IS NOT NULL),
    FOREIGN KEY (group_id) REFERENCES student_groups(id),
    FOREIGN KEY (subject_id) REFERENCES subjects(id),
    FOREIGN KEY (lecturer_id) REFERENCES lecturers(id),
    FOREIGN KEY (speaker_id) REFERENCES guest_speakers(id)
) ENGINE=InnoDB;

CREATE TABLE reviews (
    id INT AUTO_INCREMENT PRIMARY KEY,
    lesson_id INT NOT NULL,
    student_id INT NOT NULL,
    rating TINYINT NOT NULL,
    comment VARCHAR(255) NULL,
    created_at DATETIME NOT NULL,
    UNIQUE KEY uq_review (lesson_id, student_id),
    CHECK (rating BETWEEN 1 AND 5),
    FOREIGN KEY (lesson_id) REFERENCES lessons(id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Додаткові індекси (під пошук занять за датою, лекторів за прізвищем, відгуків за оцінкою)
CREATE INDEX idx_lessons_date ON lessons(lesson_date);
CREATE INDEX idx_lecturers_name ON lecturers(last_name, first_name);
CREATE INDEX idx_reviews_rating ON reviews(rating);

-- Тригери цілісності
DELIMITER $$
CREATE TRIGGER trg_lessons_check
BEFORE INSERT ON lessons
FOR EACH ROW
BEGIN
    IF NEW.subject_id IS NOT NULL THEN
        IF (SELECT program_id FROM subjects WHERE id = NEW.subject_id)
           <> (SELECT program_id FROM student_groups WHERE id = NEW.group_id) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Subject does not belong to the program of this group';
        END IF;
        IF NEW.lecturer_id IS NOT NULL AND NOT EXISTS
           (SELECT 1 FROM subject_lecturers WHERE subject_id = NEW.subject_id AND lecturer_id = NEW.lecturer_id) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lecturer does not teach this subject';
        END IF;
    END IF;
END$$

CREATE TRIGGER trg_reviews_check
BEFORE INSERT ON reviews
FOR EACH ROW
BEGIN
    IF (SELECT group_id FROM students WHERE id = NEW.student_id)
       <> (SELECT group_id FROM lessons WHERE id = NEW.lesson_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Student is not in the group of this lesson';
    END IF;
END$$
DELIMITER ;

-- Наповнення (порядок: спочатку довідники, потім залежні таблиці)
INSERT INTO programs (id, name, degree_level, duration_semesters) VALUES
  (1, 'Data Science', 'MASTER', 4),
  (2, 'Computer Science', 'BACHELOR', 8),
  (3, 'Artificial Intelligence', 'MASTER', 4),
  (4, 'Cybersecurity', 'MASTER', 4),
  (5, 'Software Engineering', 'BACHELOR', 8),
  (6, 'Business Analytics', 'MASTER', 3),
  (7, 'Applied Mathematics', 'BACHELOR', 8),
  (8, 'Robotics', 'MASTER', 4),
  (9, 'Economics', 'BACHELOR', 8),
  (10, 'Product Design', 'MASTER', 3);

INSERT INTO academic_degrees (id, name) VALUES
  (1, 'PhD'),
  (2, 'DSc'),
  (3, 'MSc'),
  (4, 'MBA'),
  (5, 'MA'),
  (6, 'BSc'),
  (7, 'Кандидат наук'),
  (8, 'Доктор наук'),
  (9, 'Магістр'),
  (10, 'Без наукового ступеня');

INSERT INTO lecturers (id, first_name, last_name, degree_id, email) VALUES
  (1, 'Ірина', 'Коваль', 1, 'lecturer1@lpnu.example'),
  (2, 'Олег', 'Мельник', 1, 'lecturer2@lpnu.example'),
  (3, 'Тарас', 'Шевчук', 2, 'lecturer3@lpnu.example'),
  (4, 'Наталія', 'Бондар', 1, 'lecturer4@lpnu.example'),
  (5, 'Андрій', 'Лисенко', 3, 'lecturer5@lpnu.example'),
  (6, 'Оксана', 'Гнатюк', 1, 'lecturer6@lpnu.example'),
  (7, 'Василь', 'Петренко', 2, 'lecturer7@lpnu.example'),
  (8, 'Марта', 'Савчук', 7, 'lecturer8@lpnu.example'),
  (9, 'Роман', 'Климчук', 1, 'lecturer9@lpnu.example'),
  (10, 'Світлана', 'Данилюк', 4, 'lecturer10@lpnu.example'),
  (11, 'Юрій', 'Яремчук', 3, 'lecturer11@lpnu.example'),
  (12, 'Галина', 'Кравець', 1, 'lecturer12@lpnu.example');

INSERT INTO companies (id, name) VALUES
  (1, 'SoftServe'),
  (2, 'EPAM Ukraine'),
  (3, 'Grammarly'),
  (4, 'Ciklum'),
  (5, 'GlobalLogic'),
  (6, 'Nokia Lviv'),
  (7, 'Intellias'),
  (8, 'Genesis'),
  (9, 'Preply'),
  (10, 'Datarobot');

INSERT INTO guest_speakers (id, first_name, last_name, company_id, job_title, email) VALUES
  (1, 'Дмитро', 'Остапчук', 1, 'Lead Data Scientist', 'speaker1@company.example'),
  (2, 'Лілія', 'Вовк', 3, 'NLP Engineer', 'speaker2@company.example'),
  (3, 'Максим', 'Рибак', 2, 'Security Architect', 'speaker3@company.example'),
  (4, 'Катерина', 'Мазур', 5, 'Data Engineer', 'speaker4@company.example'),
  (5, 'Богдан', 'Іваненко', 7, 'ML Team Lead', 'speaker5@company.example'),
  (6, 'Софія', 'Таран', 6, 'AI Researcher', 'speaker6@company.example'),
  (7, 'Артем', 'Назарук', 8, 'CTO', 'speaker7@company.example'),
  (8, 'Юлія', 'Гордієнко', 4, 'Product Manager', 'speaker8@company.example'),
  (9, 'Павло', 'Жук', 9, 'Head of Analytics', 'speaker9@company.example'),
  (10, 'Ольга', 'Білик', 10, 'Engineering Manager', 'speaker10@company.example');

INSERT INTO subjects (id, program_id, name, credits, semester) VALUES
  (1, 1, 'Machine Learning', 6, 1),
  (2, 1, 'Statistics for Data Science', 5, 1),
  (3, 1, 'Data Visualization', 4, 2),
  (4, 2, 'Algorithms and Data Structures', 6, 1),
  (5, 2, 'Operating Systems', 5, 2),
  (6, 3, 'Deep Learning', 6, 1),
  (7, 3, 'Natural Language Processing', 5, 2),
  (8, 4, 'Network Security', 5, 1),
  (9, 4, 'Applied Cryptography', 5, 2),
  (10, 5, 'Software Architecture', 5, 3),
  (11, 5, 'Software Testing', 4, 3),
  (12, 6, 'Business Analytics Methods', 5, 1),
  (13, 7, 'Linear Algebra', 6, 1),
  (14, 8, 'Robot Control Systems', 5, 2),
  (15, 9, 'Microeconomics', 5, 1);

INSERT INTO subject_lecturers (subject_id, lecturer_id) VALUES
  (1, 1),
  (2, 2),
  (3, 3),
  (4, 4),
  (5, 5),
  (6, 6),
  (7, 7),
  (8, 8),
  (9, 9),
  (10, 10),
  (11, 11),
  (12, 12),
  (13, 4),
  (14, 5),
  (15, 12);

INSERT INTO student_groups (id, program_id, name, start_year) VALUES
  (1, 1, 'DS-1', 2025),
  (2, 1, 'DS-2', 2025),
  (3, 2, 'CS-1', 2024),
  (4, 3, 'AI-1', 2025),
  (5, 4, 'CY-1', 2025),
  (6, 5, 'SE-1', 2024),
  (7, 6, 'BA-1', 2025),
  (8, 7, 'AM-1', 2024),
  (9, 8, 'RB-1', 2025),
  (10, 9, 'EC-1', 2024);

INSERT INTO students (id, group_id, first_name, last_name, email) VALUES
  (1, 1, 'Степан', 'Андрійчук', 'student1@student.example'),
  (2, 1, 'Діана', 'Бойчук', 'student2@student.example'),
  (3, 1, 'Ярослав', 'Вакуленко', 'student3@student.example'),
  (4, 2, 'Мирослава', 'Гринів', 'student4@student.example'),
  (5, 2, 'Ілля', 'Дашкевич', 'student5@student.example'),
  (6, 2, 'Анастасія', 'Єрмак', 'student6@student.example'),
  (7, 3, 'Олексій', 'Захарчук', 'student7@student.example'),
  (8, 3, 'Вікторія', 'Ковальська', 'student8@student.example'),
  (9, 3, 'Назар', 'Леськів', 'student9@student.example'),
  (10, 4, 'Юлія', 'Макар', 'student10@student.example'),
  (11, 4, 'Денис', 'Нечай', 'student11@student.example'),
  (12, 4, 'Поліна', 'Орлик', 'student12@student.example'),
  (13, 5, 'Захар', 'Пилип', 'student13@student.example'),
  (14, 5, 'Злата', 'Рудик', 'student14@student.example'),
  (15, 6, 'Кирило', 'Сич', 'student15@student.example');

INSERT INTO lessons (id, group_id, subject_id, lecturer_id, speaker_id, lesson_date, topic) VALUES
  (1, 1, 1, 1, NULL, '2026-09-07', 'Вступ до машинного навчання'),
  (2, 1, 2, 2, NULL, '2026-09-09', 'Перевірка гіпотез'),
  (3, 2, 1, 1, 1, '2026-09-14', 'ML у промисловості'),
  (4, 2, 3, 3, NULL, '2026-09-16', 'Дашборди та сторітелінг'),
  (5, 3, 4, 4, NULL, '2026-09-21', 'Складність алгоритмів'),
  (6, 3, 5, 5, NULL, '2026-09-23', 'Планування процесів'),
  (7, 4, 6, 6, 2, '2026-09-28', 'Нейронні мережі на практиці'),
  (8, 4, 7, 7, NULL, '2026-09-30', 'Мовні моделі'),
  (9, 5, 8, 8, 3, '2026-10-05', 'Безпека мережевих протоколів'),
  (10, 5, 9, 9, NULL, '2026-10-07', 'Асиметричне шифрування'),
  (11, 6, 10, 10, NULL, '2026-10-12', 'Мікросервісна архітектура'),
  (12, 1, NULL, NULL, 4, '2026-10-12', 'Гостьова лекція: дані в продакшні'),
  (13, 2, NULL, NULL, 5, '2026-10-14', 'Гостьова лекція: кар’єра в ML'),
  (14, 4, NULL, NULL, 6, '2026-10-19', 'Гостьова лекція: дослідження в ШІ'),
  (15, 4, 6, 6, 7, '2026-10-21', 'Як ШІ-продукт виходить на ринок');

INSERT INTO reviews (id, lesson_id, student_id, rating, comment, created_at) VALUES
  (1, 1, 1, 5, 'Чудово пояснює матеріал', '2026-09-07 20:00:00'),
  (2, 1, 2, 5, 'Все чітко й зрозуміло', '2026-09-07 20:00:00'),
  (3, 2, 2, 4, 'Цікаво, багато практики', '2026-09-09 20:00:00'),
  (4, 2, 3, 5, 'Все чітко й зрозуміло', '2026-09-09 20:00:00'),
  (5, 3, 4, 5, 'Чудово пояснює матеріал', '2026-09-14 20:00:00'),
  (6, 3, 5, 4, 'Дуже корисне заняття', '2026-09-14 20:00:00'),
  (7, 4, 5, 4, 'Цікаво, багато практики', '2026-09-16 20:00:00'),
  (8, 4, 6, 5, 'Все чітко й зрозуміло', '2026-09-16 20:00:00'),
  (9, 5, 7, 3, 'Нормально, але темп швидкий', '2026-09-21 20:00:00'),
  (10, 5, 8, 4, 'Дуже корисне заняття', '2026-09-21 20:00:00'),
  (11, 6, 8, 3, 'Нормально, але темп швидкий', '2026-09-23 20:00:00'),
  (12, 6, 9, 2, 'Заняття було нудним', '2026-09-23 20:00:00'),
  (13, 7, 10, 4, 'Цікаво, багато практики', '2026-09-28 20:00:00'),
  (14, 7, 11, 5, 'Все чітко й зрозуміло', '2026-09-28 20:00:00'),
  (15, 8, 11, 4, 'Цікаво, багато практики', '2026-09-30 20:00:00'),
  (16, 8, 12, 4, 'Дуже корисне заняття', '2026-09-30 20:00:00'),
  (17, 9, 13, 5, 'Чудово пояснює матеріал', '2026-10-05 20:00:00'),
  (18, 9, 14, 4, 'Дуже корисне заняття', '2026-10-05 20:00:00'),
  (19, 10, 13, 3, 'Нормально, але темп швидкий', '2026-10-07 20:00:00'),
  (20, 10, 14, 3, 'Бракувало прикладів', '2026-10-07 20:00:00'),
  (21, 11, 15, 2, 'Складно слідкувати за матеріалом', '2026-10-12 20:00:00'),
  (22, 12, 1, 5, 'Чудово пояснює матеріал', '2026-10-12 20:00:00'),
  (23, 12, 3, 4, 'Дуже корисне заняття', '2026-10-12 20:00:00'),
  (24, 13, 4, 5, 'Чудово пояснює матеріал', '2026-10-14 20:00:00'),
  (25, 13, 6, 5, 'Все чітко й зрозуміло', '2026-10-14 20:00:00'),
  (26, 14, 10, 4, 'Цікаво, багато практики', '2026-10-19 20:00:00'),
  (27, 14, 12, 5, 'Все чітко й зрозуміло', '2026-10-19 20:00:00'),
  (28, 15, 10, 5, 'Чудово пояснює матеріал', '2026-10-21 20:00:00'),
  (29, 15, 11, 4, 'Дуже корисне заняття', '2026-10-21 20:00:00');
