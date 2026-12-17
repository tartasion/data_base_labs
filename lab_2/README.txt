Варіант 53 «Збір фідбеків про лекторів/лекції». Труш Артем Володимирович

feedback_db.sql   - створює базу feedback_db, таблиці, індекси, тригери і дані (можна запускати багато разів)
queries_lab2.sql  - 5 запитів для лабораторної №2

Ubuntu (у папці з файлами):
  sudo mysql < feedback_db.sql
  sudo mysql -t < queries_lab2.sql

DBeaver: підключись як root (або користувач з правами на створення БД), відкрий файл і натисни Alt+X.
Якщо працюєш під користувачем student, спочатку виконай у терміналі:
  sudo mysql -e "GRANT ALL PRIVILEGES ON feedback_db.* TO 'student'@'localhost';"
