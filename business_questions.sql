-- ============================================================================
-- FILE    : business_questions.sql
-- PURPOSE : 10 real-world business questions answered with SQL.
-- RUN     : SIXTH (read-only).
-- NOTE    : The "Sample output" blocks were produced by running each query on the
--           sample data in a SQLite stand-in (MySQL was not available when this
--           project was built). Values are for the ORIGINAL sample data; MySQL's
--           own result grid may format columns slightly differently.
-- ============================================================================

USE ecommerce_db;

-- B1. Which month earned the highest revenue?
SELECT DATE_FORMAT(order_date, '%Y-%m') AS sales_month,
       COUNT(*)          AS orders_count,
       SUM(total_amount) AS revenue
FROM orders
WHERE status <> 'Cancelled'
GROUP BY sales_month
ORDER BY revenue DESC, sales_month
LIMIT 1;
/* Sample output:
| sales_month | orders_count | revenue  |
|-------------|--------------|----------|
| 2026-01     | 3            | 79891.00 |
*/

-- B2. Who are our top 5 customers by lifetime value?
SELECT CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
       c.city,
       COUNT(o.order_id)           AS orders_placed,
       SUM(o.total_amount)         AS lifetime_value,
       ROUND(AVG(o.total_amount),2) AS avg_order_value,
       MAX(DATE(o.order_date))     AS last_order_date
FROM customers c
INNER JOIN orders o ON o.customer_id = c.customer_id
WHERE o.status <> 'Cancelled'
GROUP BY c.customer_id, c.first_name, c.last_name, c.city
ORDER BY lifetime_value DESC, c.customer_id
LIMIT 5;
/* Sample output:
| customer_name  | city      | orders_placed | lifetime_value | avg_order_value | last_order_date |
|----------------|-----------|---------------|----------------|-----------------|-----------------|
| Priya Deshmukh | Pune      | 3             | 86594.00       | 28864.67        | 2026-10-29      |
| Siddharth Rao  | Bengaluru | 2             | 56996.00       | 28498.00        | 2026-11-25      |
| Aarav Sharma   | Mumbai    | 3             | 36295.00       | 12098.33        | 2026-09-18      |
| Aditya Joshi   | Pune      | 2             | 22496.00       | 11248.00        | 2026-11-10      |
| Karthik Reddy  | Hyderabad | 2             | 20695.00       | 10347.50        | 2026-09-05      |
*/

-- B3. Which products must be restocked, how many units, and at what cost?
--     (Rule: refill up to 2 x reorder level, priced at cost_price.)
SELECT p.product_id, p.product_name,
       i.quantity_in_stock, i.reorder_level,
       (i.reorder_level * 2 - i.quantity_in_stock)                AS units_to_order,
       (i.reorder_level * 2 - i.quantity_in_stock) * p.cost_price AS estimated_purchase_cost
FROM products p
INNER JOIN inventory i ON i.product_id = p.product_id
WHERE i.quantity_in_stock <= i.reorder_level
ORDER BY estimated_purchase_cost DESC, p.product_id;
/* Sample output:
| product_id | product_name         | quantity_in_stock | reorder_level | units_to_order | estimated_purchase_cost |
|------------|----------------------|-------------------|---------------|----------------|-------------------------|
| 7          | Laptop Pro 15        | 3                 | 5             | 7              | 329000.00               |
| 1          | Smartphone X12       | 4                 | 8             | 12             | 186000.00               |
| 10         | 1TB Portable SSD     | 0                 | 6             | 12             | 57600.00                |
| 2          | Wireless Earbuds Pro | 6                 | 15            | 24             | 36000.00                |
| 5          | Smart Watch Fit      | 7                 | 8             | 9              | 20700.00                |
*/

-- B4. What are the gross profit and margin per category?
--     (Uses the current cost_price of each product.)
SELECT c.category_name,
       SUM(oi.line_total)                                         AS revenue,
       SUM(oi.quantity * p.cost_price)                            AS cost,
       SUM(oi.line_total - oi.quantity * p.cost_price)            AS gross_profit,
       ROUND(SUM(oi.line_total - oi.quantity * p.cost_price) * 100.0
             / SUM(oi.line_total), 2)                             AS margin_pct
FROM order_items oi
INNER JOIN orders     o ON o.order_id    = oi.order_id
INNER JOIN products   p ON p.product_id  = oi.product_id
INNER JOIN categories c ON c.category_id = p.category_id
WHERE o.status <> 'Cancelled'
GROUP BY c.category_id, c.category_name
ORDER BY gross_profit DESC, c.category_name;
/* Sample output:
| category_name          | revenue   | cost      | gross_profit | margin_pct |
|------------------------|-----------|-----------|--------------|------------|
| Computers & Laptops    | 139087.00 | 113800.00 | 25287.00     | 18.18      |
| Mobiles & Accessories  | 94084.00  | 72300.00  | 21784.00     | 23.15      |
| Fashion                | 19382.00  | 10250.00  | 9132.00      | 47.12      |
| Home & Kitchen         | 18596.00  | 12600.00  | 5996.00      | 32.24      |
| Electronics            | 9496.00   | 5900.00   | 3596.00      | 37.87      |
| Sports & Fitness       | 8193.00   | 4700.00   | 3493.00      | 42.63      |
| Beauty & Personal Care | 3041.00   | 1480.00   | 1561.00      | 51.33      |
| Books                  | 2993.00   | 1660.00   | 1333.00      | 44.54      |
*/

-- B5. Which payment method is most used, and how often do payments fail?
SELECT payment_method,
       COUNT(*) AS total_payments,
       SUM(CASE WHEN payment_status = 'Completed' THEN 1 ELSE 0 END) AS completed,
       SUM(CASE WHEN payment_status = 'Pending'   THEN 1 ELSE 0 END) AS pending,
       SUM(CASE WHEN payment_status = 'Failed'    THEN 1 ELSE 0 END) AS failed,
       SUM(CASE WHEN payment_status = 'Refunded'  THEN 1 ELSE 0 END) AS refunded,
       ROUND(SUM(CASE WHEN payment_status = 'Failed' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS failure_rate_pct
FROM payments
GROUP BY payment_method
ORDER BY total_payments DESC, payment_method;
/* Sample output:
| payment_method   | total_payments | completed | pending | failed | refunded | failure_rate_pct |
|------------------|----------------|-----------|---------|--------|----------|------------------|
| UPI              | 13             | 12        | 0       | 0      | 1        | 0.00             |
| Credit Card      | 7              | 6         | 0       | 0      | 1        | 0.00             |
| Cash on Delivery | 6              | 3         | 2       | 1      | 0        | 16.67            |
| Debit Card       | 5              | 5         | 0       | 0      | 0        | 0.00             |
| Net Banking      | 3              | 2         | 1       | 0      | 0        | 0.00             |
*/

-- B6. What is the cancellation rate and how much revenue was lost?
SELECT COUNT(*) AS total_orders,
       SUM(CASE WHEN status = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled_orders,
       ROUND(SUM(CASE WHEN status = 'Cancelled' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS cancellation_rate_pct,
       SUM(CASE WHEN status = 'Cancelled' THEN total_amount ELSE 0 END) AS revenue_lost
FROM orders;
/* Sample output:
| total_orders | cancelled_orders | cancellation_rate_pct | revenue_lost |
|--------------|------------------|-----------------------|--------------|
| 34           | 3                | 8.82                  | 63995.00     |
*/

-- B7. Which cities generate the most revenue?
SELECT shipping_city,
       COUNT(*)          AS orders_count,
       SUM(total_amount) AS revenue
FROM orders
WHERE status <> 'Cancelled'
GROUP BY shipping_city
ORDER BY revenue DESC, shipping_city
LIMIT 5;
/* Sample output:
| shipping_city | orders_count | revenue   |
|---------------|--------------|-----------|
| Pune          | 5            | 109090.00 |
| Bengaluru     | 2            | 56996.00  |
| Mumbai        | 4            | 45593.00  |
| Hyderabad     | 2            | 20695.00  |
| Chennai       | 3            | 14642.00  |
*/

-- B8. Which products are "dead stock" (in stock, but not sold for 90+ days or never sold)?
--     "Today" = date of the latest order in the data.
SELECT p.product_id, p.product_name,
       i.quantity_in_stock,
       ls.last_sold_on,
       DATEDIFF((SELECT MAX(DATE(order_date)) FROM orders), ls.last_sold_on) AS days_since_last_sale,
       (i.quantity_in_stock * p.cost_price) AS money_locked_in_stock
FROM products p
INNER JOIN inventory i ON i.product_id = p.product_id
LEFT JOIN (
    SELECT oi.product_id, MAX(DATE(o.order_date)) AS last_sold_on
    FROM order_items oi
    INNER JOIN orders o ON o.order_id = oi.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY oi.product_id
) ls ON ls.product_id = p.product_id
WHERE i.quantity_in_stock > 0
  AND (ls.last_sold_on IS NULL
       OR DATEDIFF((SELECT MAX(DATE(order_date)) FROM orders), ls.last_sold_on) > 90)
ORDER BY money_locked_in_stock DESC, p.product_id;
/* Sample output:
| product_id | product_name           | quantity_in_stock | last_sold_on | days_since_last_sale | money_locked_in_stock |
|------------|------------------------|-------------------|--------------|----------------------|-----------------------|
| 6          | LED Smart TV 43 inch   | 12                | NULL         | NULL                 | 276000.00             |
| 7          | Laptop Pro 15          | 3                 | 2026-06-08   | 172                  | 141000.00             |
| 11         | Air Fryer 4L           | 18                | 2026-07-02   | 148                  | 72000.00              |
| 13         | Non-Stick Cookware Set | 40                | NULL         | NULL                 | 60000.00              |
| 16         | Running Shoes          | 30                | 2026-07-15   | 135                  | 51000.00              |
| 12         | Mixer Grinder 750W     | 22                | 2026-07-02   | 148                  | 50600.00              |
| 9          | Mechanical Keyboard    | 25                | 2026-08-09   | 110                  | 45000.00              |
| 17         | Denim Jeans            | 45                | 2026-07-15   | 135                  | 36000.00              |
... (11 rows in total, first 8 shown)
*/

-- B9. What percentage of buyers are repeat customers (2 or more orders)?
SELECT COUNT(*) AS total_buyers,
       SUM(CASE WHEN order_count >= 2 THEN 1 ELSE 0 END) AS repeat_buyers,
       ROUND(SUM(CASE WHEN order_count >= 2 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS repeat_rate_pct
FROM (
    SELECT customer_id, COUNT(*) AS order_count
    FROM orders
    WHERE status <> 'Cancelled'
    GROUP BY customer_id
) AS buyer_orders;
/* Sample output:
| total_buyers | repeat_buyers | repeat_rate_pct |
|--------------|---------------|-----------------|
| 16           | 12            | 75.00           |
*/

-- B10. Which products are frequently bought together? (self-join on order_items)
SELECT p1.product_name AS product_a,
       p2.product_name AS product_b,
       COUNT(*)        AS times_bought_together
FROM order_items a
INNER JOIN order_items b ON b.order_id = a.order_id AND a.product_id < b.product_id
INNER JOIN orders      o ON o.order_id = a.order_id
INNER JOIN products   p1 ON p1.product_id = a.product_id
INNER JOIN products   p2 ON p2.product_id = b.product_id
WHERE o.status <> 'Cancelled'
GROUP BY a.product_id, b.product_id, p1.product_name, p2.product_name
ORDER BY times_bought_together DESC, product_a, product_b
LIMIT 5;
/* Sample output:
| product_a            | product_b            | times_bought_together |
|----------------------|----------------------|-----------------------|
| Air Fryer 4L         | Mixer Grinder 750W   | 2                     |
| Phone Charger 33W    | Wireless Mouse       | 2                     |
| SQL Mastery Guide    | Data Structures in C | 2                     |
| Smartphone X12       | Wireless Earbuds Pro | 2                     |
| Data Structures in C | Moisturizer SPF 30   | 1                     |
*/
