-- ============================================================================
-- FILE    : database.sql
-- PROJECT : E-Commerce Database Management System (MySQL 8.0)
-- PURPOSE : Creates the database, 7 tables, constraints and indexes.
-- RUN     : FIRST. (Re-running drops and recreates the whole database.)
-- ============================================================================

DROP DATABASE IF EXISTS ecommerce_db;
CREATE DATABASE ecommerce_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
USE ecommerce_db;

-- ----------------------------------------------------------------------------
-- 1. CUSTOMERS : people who buy from the store
-- ----------------------------------------------------------------------------
CREATE TABLE customers (
    customer_id    INT AUTO_INCREMENT PRIMARY KEY,
    first_name     VARCHAR(50)  NOT NULL,
    last_name      VARCHAR(50)  NOT NULL,
    email          VARCHAR(100) NOT NULL,
    phone          VARCHAR(15)  NOT NULL,
    city           VARCHAR(50)  NOT NULL,
    state          VARCHAR(50)  NOT NULL,
    registered_on  DATE         NOT NULL DEFAULT (CURRENT_DATE),
    is_active      TINYINT      NOT NULL DEFAULT 1,
    CONSTRAINT uq_customers_email UNIQUE (email),
    CONSTRAINT uq_customers_phone UNIQUE (phone),
    CONSTRAINT chk_customers_email CHECK (email LIKE '%_@_%._%'),
    CONSTRAINT chk_customers_phone CHECK (CHAR_LENGTH(phone) >= 10),
    CONSTRAINT chk_customers_active CHECK (is_active IN (0, 1))
);

-- ----------------------------------------------------------------------------
-- 2. CATEGORIES : product groups (Electronics, Books, ...)
-- ----------------------------------------------------------------------------
CREATE TABLE categories (
    category_id    INT AUTO_INCREMENT PRIMARY KEY,
    category_name  VARCHAR(60)  NOT NULL,
    description    VARCHAR(200) NULL,
    CONSTRAINT uq_categories_name UNIQUE (category_name)
);

-- ----------------------------------------------------------------------------
-- 3. PRODUCTS : items for sale (each belongs to one category)
-- ----------------------------------------------------------------------------
CREATE TABLE products (
    product_id     INT AUTO_INCREMENT PRIMARY KEY,
    category_id    INT           NOT NULL,
    product_name   VARCHAR(100)  NOT NULL,
    sku            VARCHAR(20)   NOT NULL,
    price          DECIMAL(10,2) NOT NULL,
    cost_price     DECIMAL(10,2) NOT NULL,
    is_active      TINYINT       NOT NULL DEFAULT 1,
    created_at     TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_products_sku UNIQUE (sku),
    CONSTRAINT fk_products_category FOREIGN KEY (category_id)
        REFERENCES categories (category_id),
    CONSTRAINT chk_products_price CHECK (price > 0),
    CONSTRAINT chk_products_cost CHECK (cost_price >= 0 AND cost_price <= price),
    CONSTRAINT chk_products_active CHECK (is_active IN (0, 1))
);

-- ----------------------------------------------------------------------------
-- 4. INVENTORY : current stock of every product (exactly one row per product)
-- ----------------------------------------------------------------------------
CREATE TABLE inventory (
    inventory_id      INT AUTO_INCREMENT PRIMARY KEY,
    product_id        INT       NOT NULL,
    quantity_in_stock INT       NOT NULL DEFAULT 0,
    reorder_level     INT       NOT NULL DEFAULT 10,
    last_updated      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
                                ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT uq_inventory_product UNIQUE (product_id),
    CONSTRAINT fk_inventory_product FOREIGN KEY (product_id)
        REFERENCES products (product_id),
    CONSTRAINT chk_inventory_qty CHECK (quantity_in_stock >= 0),
    CONSTRAINT chk_inventory_reorder CHECK (reorder_level >= 0)
);

-- ----------------------------------------------------------------------------
-- 5. ORDERS : one row per customer order (header)
--    stock_restored = 1 once cancelled-order stock has been put back, so the
--    cancel trigger can never restore the same order twice.
-- ----------------------------------------------------------------------------
CREATE TABLE orders (
    order_id       INT AUTO_INCREMENT PRIMARY KEY,
    customer_id    INT            NOT NULL,
    order_date     DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status         VARCHAR(15)    NOT NULL DEFAULT 'Pending',
    total_amount   DECIMAL(12,2)  NOT NULL DEFAULT 0.00,
    shipping_city  VARCHAR(50)    NOT NULL,
    stock_restored TINYINT        NOT NULL DEFAULT 0,
    CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id)
        REFERENCES customers (customer_id),
    CONSTRAINT chk_orders_status CHECK
        (status IN ('Pending', 'Confirmed', 'Shipped', 'Delivered', 'Cancelled')),
    CONSTRAINT chk_orders_total CHECK (total_amount >= 0),
    CONSTRAINT chk_orders_restored CHECK (stock_restored IN (0, 1))
);

-- ----------------------------------------------------------------------------
-- 6. ORDER_ITEMS : products inside an order (detail lines)
--    unit_price is copied from products.price at purchase time, so later
--    price changes never alter old orders.
--    line_total is a generated column (quantity * unit_price).
-- ----------------------------------------------------------------------------
CREATE TABLE order_items (
    order_item_id  INT AUTO_INCREMENT PRIMARY KEY,
    order_id       INT           NOT NULL,
    product_id     INT           NOT NULL,
    quantity       INT           NOT NULL,
    unit_price     DECIMAL(10,2) NOT NULL,
    line_total     DECIMAL(12,2) GENERATED ALWAYS AS (quantity * unit_price) STORED,
    CONSTRAINT uq_order_items_order_product UNIQUE (order_id, product_id),
    CONSTRAINT fk_order_items_order FOREIGN KEY (order_id)
        REFERENCES orders (order_id),
    CONSTRAINT fk_order_items_product FOREIGN KEY (product_id)
        REFERENCES products (product_id),
    CONSTRAINT chk_order_items_qty CHECK (quantity > 0),
    CONSTRAINT chk_order_items_price CHECK (unit_price > 0)
);

-- ----------------------------------------------------------------------------
-- 7. PAYMENTS : payment made for an order
-- ----------------------------------------------------------------------------
CREATE TABLE payments (
    payment_id      INT AUTO_INCREMENT PRIMARY KEY,
    order_id        INT           NOT NULL,
    payment_date    DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    payment_method  VARCHAR(20)   NOT NULL,
    amount          DECIMAL(12,2) NOT NULL,
    payment_status  VARCHAR(15)   NOT NULL DEFAULT 'Pending',
    transaction_ref VARCHAR(40)   NULL,
    CONSTRAINT uq_payments_txn UNIQUE (transaction_ref),
    CONSTRAINT fk_payments_order FOREIGN KEY (order_id)
        REFERENCES orders (order_id),
    CONSTRAINT chk_payments_method CHECK (payment_method IN
        ('Credit Card', 'Debit Card', 'UPI', 'Net Banking', 'Cash on Delivery')),
    CONSTRAINT chk_payments_amount CHECK (amount > 0),
    CONSTRAINT chk_payments_status CHECK
        (payment_status IN ('Pending', 'Completed', 'Failed', 'Refunded'))
);

-- ----------------------------------------------------------------------------
-- INDEXES : speed up the most common filters / reports
-- (MySQL already indexes primary keys, UNIQUE columns and foreign keys.)
-- ----------------------------------------------------------------------------
CREATE INDEX idx_orders_order_date ON orders (order_date);
CREATE INDEX idx_orders_status     ON orders (status);
CREATE INDEX idx_customers_city    ON customers (city);
CREATE INDEX idx_payments_status   ON payments (payment_status);

-- Quick check: list the 7 tables that were created
SHOW TABLES;
