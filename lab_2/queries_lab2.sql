USE feedback_db;
SET NAMES utf8mb4;

-- Запит 1. Простий SELECT (фільтрація)
-- Умова: Вивести всі предмети, які викладаються лекторами з науковим ступенем PhD у програмі «Data Science».
SELECT s.id AS subject_id, s.name AS subject, s.semester,
       CONCAT(l.last_name, ' ', l.first_name) AS lecturer, d.name AS degree
FROM subjects s
JOIN programs p ON p.id = s.program_id
JOIN subject_lecturers sl ON sl.subject_id = s.id
JOIN lecturers l ON l.id = sl.lecturer_id
JOIN academic_degrees d ON d.id = l.degree_id
WHERE p.name = 'Data Science' AND d.name = 'PhD'
ORDER BY s.semester, s.name;

-- Запит 2. Агрегатна функція (AVG, COUNT)
-- Умова: Обчислити середню оцінку занять для кожного лектора за всі відгуки студентів.
SELECT l.id AS lecturer_id, CONCAT(l.last_name, ' ', l.first_name) AS lecturer,
       COUNT(r.id) AS reviews_count, ROUND(AVG(r.rating), 2) AS avg_rating
FROM lecturers l
JOIN lessons ls ON ls.lecturer_id = l.id
JOIN reviews r ON r.lesson_id = ls.id
GROUP BY l.id, l.last_name, l.first_name
ORDER BY avg_rating DESC, lecturer;

-- Запит 3. GROUP BY + HAVING
-- Умова: Порахувати кількість запрошених доповідачів, які виступали в межах кожної програми, і вивести лише ті програми, де таких доповідачів більше ніж 2.
SELECT p.id AS program_id, p.name AS program,
       COUNT(DISTINCT ls.speaker_id) AS speakers_count
FROM programs p
JOIN student_groups g ON g.program_id = p.id
JOIN lessons ls ON ls.group_id = g.id AND ls.speaker_id IS NOT NULL
GROUP BY p.id, p.name
HAVING COUNT(DISTINCT ls.speaker_id) > 2
ORDER BY speakers_count DESC, program;

-- Запит 4. JOIN (зв'язок кількох таблиць)
-- Умова: Вивести інформацію про всі заняття: назву предмета, ім'я лектора, запрошеного доповідача (якщо був), групу студентів, дату заняття та середню оцінку за відгуками.
SELECT ls.id AS lesson_id,
       COALESCE(s.name, '— (без предмета)') AS subject,
       COALESCE(CONCAT(l.first_name, ' ', l.last_name), '—') AS lecturer,
       COALESCE(CONCAT(sp.first_name, ' ', sp.last_name), '—') AS guest_speaker,
       g.name AS student_group, ls.lesson_date,
       ROUND(AVG(r.rating), 2) AS avg_rating
FROM lessons ls
JOIN student_groups g ON g.id = ls.group_id
LEFT JOIN subjects s ON s.id = ls.subject_id
LEFT JOIN lecturers l ON l.id = ls.lecturer_id
LEFT JOIN guest_speakers sp ON sp.id = ls.speaker_id
LEFT JOIN reviews r ON r.lesson_id = ls.id
GROUP BY ls.id, s.name, l.first_name, l.last_name, sp.first_name, sp.last_name, g.name, ls.lesson_date
ORDER BY ls.lesson_date, ls.id;

-- Запит 5. Складний запит (JOIN + підзапит)
-- Умова: Знайти лекторів, середня оцінка занять яких вища за середню оцінку всіх викладачів кластеру.
SELECT l.id AS lecturer_id, CONCAT(l.last_name, ' ', l.first_name) AS lecturer,
       ROUND(AVG(r.rating), 2) AS avg_rating,
       (SELECT ROUND(AVG(r2.rating), 2) FROM reviews r2
          JOIN lessons ls2 ON ls2.id = r2.lesson_id
         WHERE ls2.lecturer_id IS NOT NULL) AS cluster_avg
FROM lecturers l
JOIN lessons ls ON ls.lecturer_id = l.id
JOIN reviews r ON r.lesson_id = ls.id
GROUP BY l.id, l.last_name, l.first_name
HAVING AVG(r.rating) > (SELECT AVG(r2.rating) FROM reviews r2
                          JOIN lessons ls2 ON ls2.id = r2.lesson_id
                         WHERE ls2.lecturer_id IS NOT NULL)
ORDER BY avg_rating DESC, lecturer;
