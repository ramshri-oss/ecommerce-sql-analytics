-- ============================================================================
-- RetailPulse E-Commerce Analytics Database
-- File: sql/01_schema.sql
-- Purpose: Normalized 3NF relational schema with constraints and indexes
-- Engine: SQLite 3.x (ANSI SQL compliant; minor syntax notes for MySQL/PG)
-- ============================================================================

PRAGMA foreign_keys = ON;

DROP TABLE IF EXISTS inventory_audit;
DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS customers;

-- 1. Customers Table
CREATE TABLE customers (
    customer_id   INTEGER PRIMARY KEY AUTOINCREMENT,
    full_name     TEXT    NOT NULL,
    email         TEXT    NOT NULL UNIQUE,
    city          TEXT    NOT NULL,
    state         TEXT    NOT NULL,
    segment       TEXT    NOT NULL CHECK (segment IN ('Consumer', 'Corporate', 'Prime')),
    created_at    TEXT    NOT NULL DEFAULT (DATE('now'))
);

-- 2. Product Categories Table (3NF: eliminates transitive dependency from products)
CREATE TABLE categories (
    category_id   INTEGER PRIMARY KEY AUTOINCREMENT,
    category_name TEXT    NOT NULL UNIQUE,
    description   TEXT
);

-- 3. Products Table
CREATE TABLE products (
    product_id    INTEGER PRIMARY KEY AUTOINCREMENT,
    category_id   INTEGER NOT NULL,
    sku           TEXT    NOT NULL UNIQUE,
    product_name  TEXT    NOT NULL,
    unit_price    REAL    NOT NULL CHECK (unit_price > 0),
    cost_price    REAL    NOT NULL CHECK (cost_price > 0),
    stock_qty     INTEGER NOT NULL DEFAULT 0 CHECK (stock_qty >= 0),
    is_active     INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
    FOREIGN KEY (category_id) REFERENCES categories(category_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- 4. Orders Table
CREATE TABLE orders (
    order_id      INTEGER PRIMARY KEY AUTOINCREMENT,
    customer_id   INTEGER NOT NULL,
    order_date    TEXT    NOT NULL,
    order_status  TEXT    NOT NULL CHECK (order_status IN ('PENDING', 'SHIPPED', 'DELIVERED', 'CANCELLED')),
    shipping_city TEXT    NOT NULL,
    discount_pct  REAL    NOT NULL DEFAULT 0.0 CHECK (discount_pct >= 0 AND discount_pct <= 50),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- 5. Order Items Junction Table (Resolves Many-to-Many between Orders & Products)
-- Stores unit_price at time of purchase to preserve historical pricing (3NF)
CREATE TABLE order_items (
    order_item_id INTEGER PRIMARY KEY AUTOINCREMENT,
    order_id      INTEGER NOT NULL,
    product_id    INTEGER NOT NULL,
    quantity      INTEGER NOT NULL CHECK (quantity > 0),
    unit_price    REAL    NOT NULL CHECK (unit_price > 0),
    UNIQUE (order_id, product_id),
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(product_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- 6. Payments Table
CREATE TABLE payments (
    payment_id     INTEGER PRIMARY KEY AUTOINCREMENT,
    order_id       INTEGER NOT NULL,
    payment_method TEXT    NOT NULL CHECK (payment_method IN ('UPI', 'CARD', 'NET_BANKING', 'COD')),
    payment_status TEXT    NOT NULL CHECK (payment_status IN ('SUCCESS', 'FAILED', 'REFUNDED')),
    amount_paid    REAL    NOT NULL CHECK (amount_paid >= 0),
    paid_at        TEXT    NOT NULL,
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);

-- 7. Inventory Audit Log (Populated via Triggers on live stock changes)
CREATE TABLE inventory_audit (
    audit_id    INTEGER PRIMARY KEY AUTOINCREMENT,
    product_id  INTEGER NOT NULL,
    change_qty  INTEGER NOT NULL,
    reason      TEXT    NOT NULL,
    changed_at  TEXT    NOT NULL DEFAULT (DATETIME('now')),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);

-- ============================================================================
-- Performance Indexes for Analytical & Join Workloads
-- ============================================================================
CREATE INDEX idx_orders_customer_date ON orders(customer_id, order_date);
CREATE INDEX idx_orders_status_date   ON orders(order_status, order_date);
CREATE INDEX idx_order_items_order    ON order_items(order_id);
CREATE INDEX idx_order_items_product  ON order_items(product_id);
CREATE INDEX idx_products_category    ON products(category_id);
CREATE INDEX idx_payments_order       ON payments(order_id, payment_status);
