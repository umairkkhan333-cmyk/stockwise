-- ============================================================
-- StockWise — Complete Database Schema
-- Author: M Umair Haider
-- Database: stockwise_db
-- ============================================================

DROP DATABASE IF EXISTS stockwise_db;
CREATE DATABASE stockwise_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE stockwise_db;

-- ============================================================
-- 1. USERS (login accounts)
-- ============================================================
CREATE TABLE users (
  user_id       INT AUTO_INCREMENT PRIMARY KEY,
  username      VARCHAR(50)  NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  full_name     VARCHAR(100),
  role          ENUM('admin','manager','staff') DEFAULT 'staff',
  is_active     TINYINT(1) DEFAULT 1,
  created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================
-- 2. CATEGORIES
-- ============================================================
CREATE TABLE categories (
  category_id INT AUTO_INCREMENT PRIMARY KEY,
  name        VARCHAR(100) NOT NULL UNIQUE,
  description VARCHAR(255),
  created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================
-- 3. SUPPLIERS
-- ============================================================
CREATE TABLE suppliers (
  supplier_id    INT AUTO_INCREMENT PRIMARY KEY,
  name           VARCHAR(150) NOT NULL,
  contact_person VARCHAR(100),
  phone          VARCHAR(20),
  email          VARCHAR(100),
  address        VARCHAR(255),
  created_at     TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================
-- 4. PRODUCTS
-- ============================================================
CREATE TABLE products (
  product_id     INT AUTO_INCREMENT PRIMARY KEY,
  sku            VARCHAR(50) UNIQUE,
  name           VARCHAR(150) NOT NULL,
  category_id    INT,
  supplier_id    INT,
  cost_price     DECIMAL(10,2) DEFAULT 0.00,
  unit_price     DECIMAL(10,2) NOT NULL,
  current_stock  INT DEFAULT 0,
  reorder_level  INT DEFAULT 10,
  unit           VARCHAR(20) DEFAULT 'pcs',
  is_active      TINYINT(1) DEFAULT 1,
  created_at     TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at     TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_products_category FOREIGN KEY (category_id)
    REFERENCES categories(category_id) ON DELETE SET NULL,
  CONSTRAINT fk_products_supplier FOREIGN KEY (supplier_id)
    REFERENCES suppliers(supplier_id) ON DELETE SET NULL
);

CREATE INDEX idx_products_name  ON products(name);
CREATE INDEX idx_products_stock ON products(current_stock);

-- ============================================================
-- 5. CUSTOMERS
-- ============================================================
CREATE TABLE customers (
  customer_id INT AUTO_INCREMENT PRIMARY KEY,
  name        VARCHAR(150) NOT NULL,
  phone       VARCHAR(20),
  email       VARCHAR(100),
  address     VARCHAR(255),
  balance     DECIMAL(10,2) DEFAULT 0.00,
  created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_customers_phone ON customers(phone);

-- ============================================================
-- 6. SALES (invoices)
-- ============================================================
CREATE TABLE sales (
  sale_id        INT AUTO_INCREMENT PRIMARY KEY,
  invoice_no     VARCHAR(30) UNIQUE,
  customer_id    INT,
  user_id        INT,
  total_amount   DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  discount       DECIMAL(10,2) DEFAULT 0.00,
  paid_amount    DECIMAL(10,2) DEFAULT 0.00,
  payment_status ENUM('paid','pending','partial') DEFAULT 'pending',
  sale_date      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_sales_customer FOREIGN KEY (customer_id)
    REFERENCES customers(customer_id) ON DELETE SET NULL,
  CONSTRAINT fk_sales_user FOREIGN KEY (user_id)
    REFERENCES users(user_id) ON DELETE SET NULL
);

CREATE INDEX idx_sales_date   ON sales(sale_date);
CREATE INDEX idx_sales_status ON sales(payment_status);

-- ============================================================
-- 7. SALE ITEMS (line items per sale)
-- ============================================================
CREATE TABLE sale_items (
  item_id    INT AUTO_INCREMENT PRIMARY KEY,
  sale_id    INT NOT NULL,
  product_id INT NOT NULL,
  quantity   INT NOT NULL,
  unit_price DECIMAL(10,2) NOT NULL,
  subtotal   DECIMAL(10,2) GENERATED ALWAYS AS (quantity * unit_price) STORED,
  CONSTRAINT fk_items_sale FOREIGN KEY (sale_id)
    REFERENCES sales(sale_id) ON DELETE CASCADE,
  CONSTRAINT fk_items_product FOREIGN KEY (product_id)
    REFERENCES products(product_id)
);

-- ============================================================
-- 8. PURCHASES (stock coming IN from suppliers)
-- ============================================================
CREATE TABLE purchases (
  purchase_id    INT AUTO_INCREMENT PRIMARY KEY,
  supplier_id    INT,
  user_id        INT,
  total_amount   DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  payment_status ENUM('paid','pending','partial') DEFAULT 'pending',
  purchase_date  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_purchases_supplier FOREIGN KEY (supplier_id)
    REFERENCES suppliers(supplier_id) ON DELETE SET NULL,
  CONSTRAINT fk_purchases_user FOREIGN KEY (user_id)
    REFERENCES users(user_id) ON DELETE SET NULL
);

-- ============================================================
-- 9. PURCHASE ITEMS
-- ============================================================
CREATE TABLE purchase_items (
  item_id     INT AUTO_INCREMENT PRIMARY KEY,
  purchase_id INT NOT NULL,
  product_id  INT NOT NULL,
  quantity    INT NOT NULL,
  unit_cost   DECIMAL(10,2) NOT NULL,
  subtotal    DECIMAL(10,2) GENERATED ALWAYS AS (quantity * unit_cost) STORED,
  CONSTRAINT fk_pitems_purchase FOREIGN KEY (purchase_id)
    REFERENCES purchases(purchase_id) ON DELETE CASCADE,
  CONSTRAINT fk_pitems_product FOREIGN KEY (product_id)
    REFERENCES products(product_id)
);

-- ============================================================
-- 10. PAYMENTS (customer payments against dues)
-- ============================================================
CREATE TABLE payments (
  payment_id   INT AUTO_INCREMENT PRIMARY KEY,
  customer_id  INT,
  sale_id      INT,
  amount       DECIMAL(10,2) NOT NULL,
  method       ENUM('cash','bank','easypaisa','jazzcash','other') DEFAULT 'cash',
  notes        VARCHAR(255),
  payment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_payments_customer FOREIGN KEY (customer_id)
    REFERENCES customers(customer_id) ON DELETE CASCADE,
  CONSTRAINT fk_payments_sale FOREIGN KEY (sale_id)
    REFERENCES sales(sale_id) ON DELETE SET NULL
);

-- ============================================================
-- 11. STOCK MOVEMENTS (audit trail)
-- ============================================================
CREATE TABLE stock_movements (
  movement_id   INT AUTO_INCREMENT PRIMARY KEY,
  product_id    INT NOT NULL,
  change_qty    INT NOT NULL,
  reason        VARCHAR(100),
  reference_id  INT,
  movement_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_movements_product FOREIGN KEY (product_id)
    REFERENCES products(product_id) ON DELETE CASCADE
);

CREATE INDEX idx_movements_product ON stock_movements(product_id);
CREATE INDEX idx_movements_date    ON stock_movements(movement_date);

-- ============================================================
-- VIEWS
-- ============================================================

CREATE VIEW v_low_stock AS
SELECT product_id, sku, name, current_stock, reorder_level,
       (reorder_level - current_stock) AS qty_to_order
FROM products
WHERE current_stock <= reorder_level AND is_active = 1;

CREATE VIEW v_customer_dues AS
SELECT c.customer_id, c.name, c.phone,
       COALESCE(SUM(s.total_amount - s.paid_amount), 0) AS total_due
FROM customers c
LEFT JOIN sales s ON s.customer_id = c.customer_id
                 AND s.payment_status IN ('pending','partial')
GROUP BY c.customer_id, c.name, c.phone;

-- ============================================================
-- SEED DATA
-- ============================================================

-- Password for all users: admin123
INSERT INTO users (username, password_hash, full_name, role) VALUES
('admin',   '$2b$10$Q7Z8Yh9nJmLpKq3xVbN2vOY1uXcTfRwSaEdGhIjKlMnOpQrStUvWx', 'M Umair Haider', 'admin'),
('manager', '$2b$10$Q7Z8Yh9nJmLpKq3xVbN2vOY1uXcTfRwSaEdGhIjKlMnOpQrStUvWx', 'Store Manager',   'manager'),
('staff1',  '$2b$10$Q7Z8Yh9nJmLpKq3xVbN2vOY1uXcTfRwSaEdGhIjKlMnOpQrStUvWx', 'Sales Staff',     'staff');

INSERT INTO categories (name, description) VALUES
('Beverages',  'Cold drinks, juices, water'),
('Snacks',     'Chips, biscuits, chocolates'),
('Stationery', 'Pens, notebooks, files'),
('Grocery',    'Rice, flour, oil, sugar'),
('Dairy',      'Milk, yogurt, cheese, butter');

INSERT INTO suppliers (name, contact_person, phone, email, address) VALUES
('Alpha Distributors', 'Ahmed Khan',  '0300-1234567', 'alpha@example.com', 'Lahore'),
('Beta Traders',       'Sara Ali',    '0321-9876543', 'beta@example.com',  'Karachi'),
('Gamma Wholesale',    'Bilal Ahmed', '0333-5556677', 'gamma@example.com', 'Islamabad');

INSERT INTO products (sku, name, category_id, supplier_id, cost_price, unit_price, current_stock, reorder_level, unit) VALUES
('BEV-001', 'Cola 500ml',         1, 1, 45.00,   60.00,   120, 20, 'bottle'),
('BEV-002', 'Mineral Water 1.5L', 1, 1, 30.00,   50.00,   200, 30, 'bottle'),
('BEV-003', 'Mango Juice 1L',     1, 2, 120.00,  160.00,   45, 15, 'pack'),
('SNK-001', 'Potato Chips Small', 2, 1, 20.00,   40.00,     8, 25, 'pack'),
('SNK-002', 'Chocolate Bar',      2, 2, 80.00,   120.00,   60, 20, 'pcs'),
('STA-001', 'Ball Pen Blue',      3, 3, 10.00,   25.00,   300, 50, 'pcs'),
('STA-002', 'Notebook 100pg',     3, 3, 60.00,   100.00,   75, 20, 'pcs'),
('GRO-001', 'Basmati Rice 5kg',   4, 1, 1200.00, 1450.00,  30, 10, 'bag'),
('GRO-002', 'Cooking Oil 1L',     4, 2, 350.00,  420.00,   55, 15, 'bottle'),
('DRY-001', 'Fresh Milk 1L',      5, 1, 180.00,  220.00,   12, 30, 'pack');

INSERT INTO customers (name, phone, email, address) VALUES
('Walk-in Customer', NULL, NULL, NULL),
('Ali Raza',    '0300-1111111', 'ali@example.com',   'Lahore'),
('Fatima Noor', '0321-2222222', 'fatima@example.com','Karachi'),
('Hassan Ahmed','0333-3333333', 'hassan@example.com','Islamabad'),
('Ayesha Khan', '0345-4444444', 'ayesha@example.com','Multan');

-- Sample sales
INSERT INTO sales (invoice_no, customer_id, user_id, total_amount, paid_amount, payment_status) VALUES
('INV-1001', 2, 1, 620.00, 620.00, 'paid'),
('INV-1002', 3, 1, 480.00, 200.00, 'partial'),
('INV-1003', 4, 2, 250.00,   0.00, 'pending');

INSERT INTO sale_items (sale_id, product_id, quantity, unit_price) VALUES
(1, 1, 5, 60.00),
(1, 2, 4, 50.00),
(1, 5, 1, 120.00);

INSERT INTO sale_items (sale_id, product_id, quantity, unit_price) VALUES
(2, 3, 3, 160.00);

INSERT INTO sale_items (sale_id, product_id, quantity, unit_price) VALUES
(3, 7, 2, 100.00),
(3, 6, 2, 25.00);

-- Sample purchase
INSERT INTO purchases (supplier_id, user_id, total_amount, payment_status) VALUES
(1, 1, 5000.00, 'paid');

INSERT INTO purchase_items (purchase_id, product_id, quantity, unit_cost) VALUES
(1, 1, 50, 45.00),
(1, 4, 100, 20.00);

-- Sample payment
INSERT INTO payments (customer_id, sale_id, amount, method, notes) VALUES
(3, 2, 200.00, 'cash', 'Partial payment for INV-1002');

-- Stock movements
INSERT INTO stock_movements (product_id, change_qty, reason, reference_id) VALUES
(1, -5,  'Sale #1',     1),
(2, -4,  'Sale #1',     1),
(3, -3,  'Sale #2',     2),
(1, 50,  'Purchase #1', 1),
(4, 100, 'Purchase #1', 1);

-- ============================================================
-- VERIFICATION
-- ============================================================
SELECT 'Users'        AS table_name, COUNT(*) AS rows_count FROM users
UNION ALL SELECT 'Categories',   COUNT(*) FROM categories
UNION ALL SELECT 'Suppliers',    COUNT(*) FROM suppliers
UNION ALL SELECT 'Products',     COUNT(*) FROM products
UNION ALL SELECT 'Customers',    COUNT(*) FROM customers
UNION ALL SELECT 'Sales',        COUNT(*) FROM sales
UNION ALL SELECT 'Sale Items',   COUNT(*) FROM sale_items
UNION ALL SELECT 'Purchases',    COUNT(*) FROM purchases
UNION ALL SELECT 'Payments',     COUNT(*) FROM payments
UNION ALL SELECT 'Stock Mov',    COUNT(*) FROM stock_movements;