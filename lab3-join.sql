-- ============================================================
-- Лабораторная работа №3 «Межтабличные связи»
-- Вариант 40
-- БД: items_db (PostgreSQL), таблицы: items, item_types
-- ============================================================
-- Вариант 40: вывести информацию обо всех предметах и видах,
-- к которым они относятся:
--   1) если предмет относится к незарегистрированному в БД виду —
--      оставить пустое поле (LEFT JOIN, у предмета item_type_id = 999);
--   2) если вид не включает ни одного предмета — оставить пустое
--      поле (RIGHT JOIN, вид «Пустые доспехи»).
-- ============================================================

-- ============================================================
-- 0. Проверка ссылочной целостности до нарушения:
--    в ERD между items и item_types есть связь по внешнему ключу.
-- ============================================================
SELECT conname AS constraint_name,
       conrelid::regclass AS table_name,
       confrelid::regclass AS referenced_table
FROM pg_constraint
WHERE contype = 'f'
  AND conrelid = 'items'::regclass;

-- ============================================================
-- 1. Нарушение ссылочной целостности данных.
--    Снимаем внешний ключ и добавляем предмет с несуществующим
--    видом item_type_id = 999 (в item_types такого вида нет).
-- ============================================================
ALTER TABLE items
    DROP CONSTRAINT IF EXISTS fk_items_item_types;

INSERT INTO items
    (item_name, characteristic, item_type_id, rarity, price, is_tradeable, is_sellable)
VALUES
    ('Стеклянная кираса без вида',
     'Предмет с незарегистрированным видом в базе данных',
     999, 'Редкий', 1234.00, TRUE, TRUE);

-- ============================================================
-- 2. Запрос с левосторонним соединением (LEFT JOIN).
--    Выводит все предметы, включая предмет с незарегистрированным
--    видом: в его строке поля вида будут NULL (пустые).
-- ============================================================
SELECT i.item_id,
       i.item_name,
       i.item_type_id,
       it.type_name,
       it.collection,
       it.drop_probability
FROM items AS i
LEFT JOIN item_types AS it ON it.item_type_id = i.item_type_id
ORDER BY (it.item_type_id IS NULL) DESC, i.item_id;

-- ============================================================
-- 3. Запрос с правосторонним соединением (RIGHT JOIN).
--    Выводит все виды, включая вид «Пустые доспехи», к которому
--    не относится ни один предмет: в его строке поля предмета
--    будут NULL (пустые).
-- ============================================================
SELECT i.item_id,
       i.item_name,
       i.item_type_id,
       it.item_type_id AS type_id,
       it.type_name,
       it.collection,
       it.drop_probability
FROM items AS i
RIGHT JOIN item_types AS it ON it.item_type_id = i.item_type_id
ORDER BY (i.item_id IS NULL) DESC, it.item_type_id, i.item_id;

-- ============================================================
-- 4. Запрос, выявляющий нарушение ссылочной целостности:
--    предметы, для которых в item_types нет соответствующего вида.
-- ============================================================
SELECT i.item_id,
       i.item_name,
       i.item_type_id
FROM items AS i
LEFT JOIN item_types AS it ON it.item_type_id = i.item_type_id
WHERE it.item_type_id IS NULL;

-- ============================================================
-- 5. Восстановление ссылочной целостности данных:
--    удаляем битую запись и возвращаем внешний ключ.
-- ============================================================
DELETE FROM items
WHERE item_type_id = 999;

ALTER TABLE items
    ADD CONSTRAINT fk_items_item_types
    FOREIGN KEY (item_type_id)
    REFERENCES item_types(item_type_id)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- Контроль: нарушение устранено, внешний ключ на месте.
SELECT conname AS constraint_name,
       conrelid::regclass AS table_name,
       confrelid::regclass AS referenced_table
FROM pg_constraint
WHERE contype = 'f'
  AND conrelid = 'items'::regclass;
