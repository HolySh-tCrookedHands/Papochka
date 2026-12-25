CREATE DATABASE IF NOT EXISTS papochka_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE papochka_db;

-- 1. Позиции основного меню
CREATE TABLE IF NOT EXISTS menu_items (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    category ENUM('coffee', 'tea', 'dessert', 'other') NOT NULL DEFAULT 'coffee',
    base_price DECIMAL(10, 2) NOT NULL,
    is_available BOOLEAN NOT NULL DEFAULT TRUE
) ENGINE=InnoDB;

-- 2. Модификаторы (объем, молоко, сиропы, допы)
CREATE TABLE IF NOT EXISTS modifiers (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    mod_type ENUM('size', 'milk', 'syrup', 'extra') NOT NULL,
    extra_price DECIMAL(10, 2) NOT NULL DEFAULT 0.00,
    is_available BOOLEAN NOT NULL DEFAULT TRUE
) ENGINE=InnoDB;

-- 3. Заказы (шапка чека и статус для бариста, кухни и табло)
CREATE TABLE IF NOT EXISTS orders (
    id INT AUTO_INCREMENT PRIMARY KEY,
    order_number VARCHAR(10) NOT NULL, -- Например: A-01, A-15
    status ENUM('new', 'preparing', 'ready', 'completed', 'cancelled') NOT NULL DEFAULT 'new',
    total_price DECIMAL(10, 2) NOT NULL,
    comment VARCHAR(255) NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 4. Позиции внутри заказа
CREATE TABLE IF NOT EXISTS order_items (
    id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    menu_item_id INT NOT NULL,
    quantity INT NOT NULL DEFAULT 1,
    -- Список выбранных модификаторов в JSON, напр.: [{"id": 5, "name": "Кокосовое молоко", "price": 80}]
    modifiers LONGTEXT CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NULL CHECK (JSON_VALID(modifiers)),
    -- Фиксируем цену за 1 шт. на момент оформления (база + модификаторы)
    unit_price DECIMAL(10, 2) NOT NULL,
    FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE,
    FOREIGN KEY (menu_item_id) REFERENCES menu_items(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ==========================================
-- Наполняем тестовыми данными для кофейни Papochka
-- ==========================================

INSERT INTO menu_items (name, category, base_price) VALUES
('Эспрессо', 'coffee', 150.00),
('Американо', 'coffee', 180.00),
('Капучино', 'coffee', 220.00),
('Латте', 'coffee', 240.00),
('Раф Ванильный', 'coffee', 280.00),
('Флэт Уайт', 'coffee', 250.00),
('Матча Латте', 'tea', 270.00),
('Облепиховый чай', 'tea', 260.00),
('Круассан классический', 'dessert', 160.00),
('Чизкейк Нью-Йорк', 'dessert', 290.00);

INSERT INTO modifiers (name, mod_type, extra_price) VALUES
('Стандарт (250 мл)', 'size', 0.00),
('Большой (350 мл)', 'size', 60.00),
('Макси (450 мл)', 'size', 110.00),
('Обычное молоко', 'milk', 0.00),
('Кокосовое молоко', 'milk', 80.00),
('Миндальное молоко', 'milk', 80.00),
('Банановое молоко', 'milk', 80.00),
('Безлактозное молоко', 'milk', 50.00),
('Сироп Карамель', 'syrup', 40.00),
('Сироп Ваниль', 'syrup', 40.00),
('Сироп Лесной орех', 'syrup', 40.00),
('Доп. шот эспрессо', 'extra', 60.00),
('Корица', 'extra', 0.00);

-- Тестовые заказы для проверки экранов кухни и клиентов
INSERT INTO orders (order_number, status, total_price, comment) VALUES
('A-01', 'preparing', 320.00, 'Погорячее, пожалуйста'),
('A-02', 'ready', 480.00, NULL),
('A-03', 'new', 270.00, 'Без сахара');

INSERT INTO order_items (order_id, menu_item_id, quantity, modifiers, unit_price) VALUES
(1, 3, 1, '[{"id": 2, "name": "Большой (350 мл)", "price": 60}, {"id": 9, "name": "Сироп Карамель", "price": 40}, {"id": 13, "name": "Корица", "price": 0}]', 320.00),
(2, 4, 1, '[{"id": 5, "name": "Кокосовое молоко", "price": 80}]', 320.00),
(2, 9, 1, '[]', 160.00),
(3, 7, 1, '[]', 270.00);

