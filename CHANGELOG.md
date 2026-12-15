# v0.01
- Фронтенд с тремя демонстрационными ролями и каталогом КТП.
- Черновая SQL-схема и RPC, генератор логинов и серверное управление учениками.
- Фиксация педагогических правил и дорожной карты.
- Без подключения к внешнему серверу.

## v0.02 — Administration
- Server-authorized provisioning, class creation, teacher assignment, student management.
- Student catalog replaced by 37 planned adventures; no assessment labels or raw lesson list.
- Existing database and login retained. Apply migration 002 only.

## v0.03
- Server-validated session restoration, 8-hour existing lifetime.
- Student generated passwords 8 chars, manual reset 7+; teacher generated 12.
- Training catalog moved inside mode.
- First powers route with 8 stages, server checking, hints and scoped teacher progress.

## v0.04 — Adventure
- Четыре стабильные восходящие схемы карты, восемь SVG-эмблем, отдельное вступление и экран решения, обратная связь и итог.
- Вариативные числовые задания по степеням, двухступенчатая помощь, сохранение незавершённого вопроса, независимое повторение пройденных уровней.
- Локальный лисёнок с отключаемыми реакциями и поддержкой reduced motion.
- Аддитивная миграция 004 и безопасная обёртка для старой RPC. Отдельный SQL smoke-тест с rollback.
- Восемь unit-тестов; браузерная и серверная интеграция ожидают проверки.

## v0.04c — Visual polish
- Corrected locally scoped KaTeX CSS: visible formula + hidden accessible MathML, proper fractions and sizing.
- Larger math, stretchy parentheses, separated domain conditions; narrow formulas scroll without splitting terms.
- Round-only map hover and keyboard focus; current level stays highlighted.
- No database migration, no change to tasks, answers, ranks, or server logic.

## v0.05 + v0.06 — демонстрационная сборка
- Сбалансированы вычисления в Мире степеней; максимальный модуль нового числового ответа — 1000.
- Прогулка: алгебра, I четверть, пять тем по два задания; обратная связь, итоговая карта знаний, история.
- Мой результат: разделы «Степень с целым показателем» и «Многочлены», 10 заданий, 25 минут по времени сервера, одна попытка на раздел в календарный день Казахстана. Ученик получает только итоговый балл.
- Учитель: история завершённых работ в назначенных классах по алгебре, разбор каждого ответа, фильтры, CSV.
- Ранги, авторизация, дизайн карты и лисёнок без изменений. Остальные четверти и геометрия в новых режимах пока не реализованы; прямой переход к тренировке доступен только для Мира степеней.
- Установка поверх v0.04c: выполнить 005_006_modes.sql, затем smoke_005_006.sql, затем загрузить пять файлов патча с сохранением структуры папок. KaTeX повторно не загружать.
- Проверки: 12 прежних Node-тестов; отрисовка 82 шаблонов с формулами; изолированные сценарии двух режимов и учительского отчёта в Chromium (1280/390/320 px, имитация RPC). SQL на живой базе не запускался; полный браузерный запуск заблокирован средой.
