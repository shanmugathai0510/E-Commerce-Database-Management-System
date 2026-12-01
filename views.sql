-- ============================================================================
-- FILE    : views.sql
-- PURPOSE : Creates 2 reporting views.
--             1. vw_order_details    - one row per order line (who bought what)
--             2. vw_inventory_status - stock level and stock status per product
-- RUN     : THIRD (after sample_data.sql).
-- NOTE    : The "Sample output" blocks were produced by running each query on the
--           sample data in a SQLite stand-in (MySQL was not available when this
--           project was built). Values are for the ORIGINAL sample data; MySQL's
--           own result grid may format columns slightly differently.
-- ============================================================================

USE ecommerce_db;

-- ----------------------------------------------------------------------------
-- VIEW 1 : vw_order_details
-- Joins orders, customers, order_items, products, categories and payments.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_order_details AS
SELECT
    o.order_id,
    o.order_date,
    o.status              AS order_status,
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    o.shipping_city,
    p.product_id,
    p.product_name,
    cat.category_name,
    oi.quantity,
    oi.unit_price,
    oi.line_total,
    pay.payment_method,
    pay.payment_status
FROM orders o
INNER JOIN customers   c   ON c.customer_id  = o.customer_id
INNER JOIN order_items oi  ON oi.order_id    = o.order_id
INNER JOIN products    p   ON p.product_id   = oi.product_id
INNER JOIN categories  cat ON cat.category_id = p.category_id
LEFT  JOIN payments    pay ON pay.order_id   = o.order_id;

-- ----------------------------------------------------------------------------
-- VIEW 2 : vw_inventory_status
-- Shows every product with its stock status and the value of stock held.
--   Out of Stock : quantity = 0
--   Low Stock    : quantity <= reorder_level
--   In Stock     : everything else
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_inventory_status AS
SELECT
    p.product_id,
    p.product_name,
    p.sku,
    cat.category_name,
    i.quantity_in_stock,
    i.reorder_level,
    CASE
        WHEN i.quantity_in_stock = 0                   THEN 'Out of Stock'
        WHEN i.quantity_in_stock <= i.reorder_level    THEN 'Low Stock'
        ELSE 'In Stock'
    END AS stock_status,
    (i.quantity_in_stock * p.cost_price) AS stock_value,
    i.last_updated
FROM products p
INNER JOIN inventory  i   ON i.product_id    = p.product_id
INNER JOIN categories cat ON cat.category_id = p.category_id;

-- ----------------------------------------------------------------------------
-- HOW TO USE THE VIEWS
-- ----------------------------------------------------------------------------

-- All lines of order 2
SELECT order_id, customer_name, product_name, quantity, line_total, order_status
FROM vw_order_details
WHERE order_id = 2;
/* Sample output:
| order_id | customer_name  | product_name   | quantity | line_total | order_status |
|----------|----------------|----------------|----------|------------|--------------|
| 2        | Priya Deshmukh | Laptop Pro 15  | 1        | 54999.00   | Delivered    |
| 2        | Priya Deshmukh | Wireless Mouse | 1        | 599.00     | Delivered    |
*/

-- Revenue by category using the view (cancelled orders excluded)
SELECT category_name, SUM(line_total) AS revenue
FROM vw_order_details
WHERE order_status <> 'Cancelled'
GROUP BY category_name
ORDER BY revenue DESC, category_name;
/* Sample output:
| category_name          | revenue   |
|------------------------|-----------|
| Computers & Laptops    | 139087.00 |
| Mobiles & Accessories  | 94084.00  |
| Fashion                | 19382.00  |
| Home & Kitchen         | 18596.00  |
| Electronics            | 9496.00   |
| Sports & Fitness       | 8193.00   |
| Beauty & Personal Care | 3041.00   |
| Books                  | 2993.00   |
*/

-- Products that need attention (not 'In Stock')
SELECT product_id, product_name, quantity_in_stock, reorder_level, stock_status
FROM vw_inventory_status
WHERE stock_status <> 'In Stock'
ORDER BY quantity_in_stock, product_id;
/* Sample output:
| product_id | product_name         | quantity_in_stock | reorder_level | stock_status |
|------------|----------------------|-------------------|---------------|--------------|
| 10         | 1TB Portable SSD     | 0                 | 6             | Out of Stock |
| 7          | Laptop Pro 15        | 3                 | 5             | Low Stock    |
| 1          | Smartphone X12       | 4                 | 8             | Low Stock    |
| 2          | Wireless Earbuds Pro | 6                 | 15            | Low Stock    |
| 5          | Smart Watch Fit      | 7                 | 8             | Low Stock    |
*/

-- Count of products in each stock status
SELECT stock_status, COUNT(*) AS products
FROM vw_inventory_status
GROUP BY stock_status
ORDER BY products DESC, stock_status;
/* Sample output:
| stock_status | products |
|--------------|----------|
| In Stock     | 19       |
| Low Stock    | 4        |
| Out of Stock | 1        |
*/
