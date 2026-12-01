-- ============================================================================
-- FILE    : queries.sql
-- PURPOSE : 25 useful queries - SELECT, WHERE, JOIN, GROUP BY, HAVING,
--           subqueries, aggregate functions, sales reports, window function.
-- RUN     : FIFTH (after procedures_triggers.sql). Read-only: no data changes.
-- NOTE    : The "Sample output" blocks were produced by running each query on the
--           sample data in a SQLite stand-in (MySQL was not available when this
--           project was built). Values are for the ORIGINAL sample data; MySQL's
--           own result grid may format columns slightly differently.
-- ============================================================================

USE ecommerce_db;

-- Q1. Customers from Maharashtra (SELECT, WHERE, ORDER BY)
SELECT customer_id, CONCAT(first_name, ' ', last_name) AS customer_name, city, state
FROM customers
WHERE state = 'Maharashtra'
ORDER BY first_name;
/* Sample output:
| customer_id | customer_name  | city   | state       |
|-------------|----------------|--------|-------------|
| 1           | Aarav Sharma   | Mumbai | Maharashtra |
| 11          | Aditya Joshi   | Pune   | Maharashtra |
| 17          | Manish Tiwari  | Nagpur | Maharashtra |
| 14          | Pooja Mehta    | Mumbai | Maharashtra |
| 2           | Priya Deshmukh | Pune   | Maharashtra |
| 3           | Rohan Patil    | Nashik | Maharashtra |
| 4           | Sneha Kulkarni | Nagpur | Maharashtra |
*/

-- Q2. Products priced between 1000 and 5000 (BETWEEN)
SELECT product_id, product_name, price
FROM products
WHERE price BETWEEN 1000 AND 5000
ORDER BY price DESC, product_id;
/* Sample output:
| product_id | product_name           | price   |
|------------|------------------------|---------|
| 5          | Smart Watch Fit        | 3499.00 |
| 12         | Mixer Grinder 750W     | 3299.00 |
| 9          | Mechanical Keyboard    | 2999.00 |
| 16         | Running Shoes          | 2999.00 |
| 2          | Wireless Earbuds Pro   | 2499.00 |
| 13         | Non-Stick Cookware Set | 2499.00 |
| 4          | Bluetooth Speaker Mini | 1999.00 |
| 21         | Dumbbell Set 10kg      | 1799.00 |
... (10 rows in total, first 8 shown)
*/

-- Q3. Search products by keyword (LIKE, OR)
SELECT product_id, product_name, price
FROM products
WHERE product_name LIKE '%Smart%' OR product_name LIKE '%Wireless%'
ORDER BY product_name;
/* Sample output:
| product_id | product_name         | price    |
|------------|----------------------|----------|
| 6          | LED Smart TV 43 inch | 27999.00 |
| 5          | Smart Watch Fit      | 3499.00  |
| 1          | Smartphone X12       | 18999.00 |
| 2          | Wireless Earbuds Pro | 2499.00  |
| 8          | Wireless Mouse       | 599.00   |
*/

-- Q4. Customers who registered in 2025 (date range filter)
SELECT customer_id, CONCAT(first_name, ' ', last_name) AS customer_name, registered_on
FROM customers
WHERE registered_on >= '2025-01-01' AND registered_on < '2026-01-01'
ORDER BY registered_on;
/* Sample output:
| customer_id | customer_name | registered_on |
|-------------|---------------|---------------|
| 5           | Vikram Singh  | 2025-01-10    |
| 6           | Ananya Iyer   | 2025-02-18    |
| 7           | Karthik Reddy | 2025-03-05    |
| 8           | Meera Nair    | 2025-04-22    |
| 9           | Rahul Verma   | 2025-05-30    |
| 10          | Isha Gupta    | 2025-06-14    |
| 11          | Aditya Joshi  | 2025-07-08    |
| 12          | Neha Bansal   | 2025-08-19    |
... (11 rows in total, first 8 shown)
*/

-- Q5. Number of customers in each city (GROUP BY, COUNT)
SELECT state, city, COUNT(*) AS total_customers
FROM customers
GROUP BY state, city
ORDER BY total_customers DESC, city;
/* Sample output:
| state       | city      | total_customers |
|-------------|-----------|-----------------|
| Gujarat     | Ahmedabad | 2               |
| Karnataka   | Bengaluru | 2               |
| Tamil Nadu  | Chennai   | 2               |
| Delhi       | Delhi     | 2               |
| Telangana   | Hyderabad | 2               |
| Rajasthan   | Jaipur    | 2               |
| Maharashtra | Mumbai    | 2               |
| Maharashtra | Nagpur    | 2               |
... (11 rows in total, first 8 shown)
*/

-- Q6. Products and average price per category (LEFT JOIN, GROUP BY, AVG)
SELECT c.category_name,
       COUNT(p.product_id)    AS total_products,
       ROUND(AVG(p.price), 2) AS avg_price
FROM categories c
LEFT JOIN products p ON p.category_id = c.category_id
GROUP BY c.category_id, c.category_name
ORDER BY total_products DESC, c.category_name;
/* Sample output:
| category_name          | total_products | avg_price |
|------------------------|----------------|-----------|
| Computers & Laptops    | 4              | 16274.00  |
| Fashion                | 4              | 1474.00   |
| Electronics            | 3              | 11165.67  |
| Home & Kitchen         | 3              | 3932.33   |
| Mobiles & Accessories  | 3              | 7432.33   |
| Sports & Fitness       | 3              | 1265.67   |
| Beauty & Personal Care | 2              | 349.00    |
| Books                  | 2              | 424.00    |
*/

-- Q7. Product catalogue with category and current stock (3-table JOIN)
SELECT p.product_id, p.product_name, c.category_name, p.price, i.quantity_in_stock
FROM products p
INNER JOIN categories c ON c.category_id = p.category_id
INNER JOIN inventory  i ON i.product_id  = p.product_id
ORDER BY c.category_name, p.product_name;
/* Sample output:
| product_id | product_name           | category_name          | price    | quantity_in_stock |
|------------|------------------------|------------------------|----------|-------------------|
| 23         | Face Wash 100ml        | Beauty & Personal Care | 249.00   | 100               |
| 24         | Moisturizer SPF 30     | Beauty & Personal Care | 449.00   | 65                |
| 19         | Data Structures in C   | Books                  | 399.00   | 75                |
| 18         | SQL Mastery Guide      | Books                  | 449.00   | 90                |
| 10         | 1TB Portable SSD       | Computers & Laptops    | 6499.00  | 0                 |
| 7          | Laptop Pro 15          | Computers & Laptops    | 54999.00 | 3                 |
| 9          | Mechanical Keyboard    | Computers & Laptops    | 2999.00  | 25                |
| 8          | Wireless Mouse         | Computers & Laptops    | 599.00   | 60                |
... (24 rows in total, first 8 shown)
*/

-- Q8. Ten most recent orders with customer name (JOIN, ORDER BY, LIMIT)
SELECT o.order_id, DATE(o.order_date) AS order_day,
       CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
       o.status, o.total_amount
FROM orders o
INNER JOIN customers c ON c.customer_id = o.customer_id
ORDER BY o.order_date DESC
LIMIT 10;
/* Sample output:
| order_id | order_day  | customer_name   | status    | total_amount |
|----------|------------|-----------------|-----------|--------------|
| 34       | 2026-11-27 | Vikram Singh    | Confirmed | 1148.00      |
| 33       | 2026-11-25 | Siddharth Rao   | Confirmed | 1997.00      |
| 32       | 2026-11-20 | Meera Nair      | Cancelled | 2998.00      |
| 31       | 2026-11-15 | Neha Bansal     | Pending   | 1999.00      |
| 30       | 2026-11-10 | Aditya Joshi    | Pending   | 998.00       |
| 29       | 2026-11-04 | Isha Gupta      | Confirmed | 1196.00      |
| 28       | 2026-10-29 | Priya Deshmukh  | Confirmed | 21498.00     |
| 27       | 2026-10-20 | Divya Choudhary | Shipped   | 2697.00      |
... (10 rows in total, first 8 shown)
*/

-- Q9. Full details of one order - order 22 (4-table JOIN)
SELECT o.order_id, CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
       p.product_name, cat.category_name, oi.quantity, oi.unit_price, oi.line_total
FROM orders o
INNER JOIN customers   c   ON c.customer_id   = o.customer_id
INNER JOIN order_items oi  ON oi.order_id     = o.order_id
INNER JOIN products    p   ON p.product_id    = oi.product_id
INNER JOIN categories  cat ON cat.category_id = p.category_id
WHERE o.order_id = 22
ORDER BY oi.order_item_id;
/* Sample output:
| order_id | customer_name | product_name         | category_name          | quantity | unit_price | line_total |
|----------|---------------|----------------------|------------------------|----------|------------|------------|
| 22       | Kavya Menon   | SQL Mastery Guide    | Books                  | 1        | 449.00     | 449.00     |
| 22       | Kavya Menon   | Data Structures in C | Books                  | 1        | 399.00     | 399.00     |
| 22       | Kavya Menon   | Moisturizer SPF 30   | Beauty & Personal Care | 2        | 449.00     | 898.00     |
*/

-- Q10. Customers who never placed an order (LEFT JOIN ... IS NULL)
SELECT c.customer_id, CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
       c.city, c.is_active
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL
ORDER BY c.customer_id;
/* Sample output:
| customer_id | customer_name | city      | is_active |
|-------------|---------------|-----------|-----------|
| 19          | Harsh Agarwal | Hyderabad | 1         |
| 20          | Tanvi Shah    | Ahmedabad | 0         |
*/

-- Q11. Products that were never ordered (LEFT JOIN ... IS NULL)
SELECT p.product_id, p.product_name, p.price
FROM products p
LEFT JOIN order_items oi ON oi.product_id = p.product_id
WHERE oi.order_item_id IS NULL
ORDER BY p.product_id;
/* Sample output:
| product_id | product_name           | price    |
|------------|------------------------|----------|
| 6          | LED Smart TV 43 inch   | 27999.00 |
| 13         | Non-Stick Cookware Set | 2499.00  |
| 22         | Badminton Racket Pair  | 1299.00  |
*/

-- Q12. Sales KPIs, cancelled orders excluded (COUNT, SUM, AVG, MIN, MAX)
SELECT COUNT(*)                   AS total_orders,
       SUM(total_amount)          AS total_revenue,
       ROUND(AVG(total_amount),2) AS avg_order_value,
       MIN(total_amount)          AS smallest_order,
       MAX(total_amount)          AS largest_order
FROM orders
WHERE status <> 'Cancelled';
/* Sample output:
| total_orders | total_revenue | avg_order_value | smallest_order | largest_order |
|--------------|---------------|-----------------|----------------|---------------|
| 31           | 294872.00     | 9512.00         | 998.00         | 55598.00      |
*/

-- Q13. Monthly sales report (GROUP BY on a date part)
SELECT DATE_FORMAT(order_date, '%Y-%m') AS sales_month,
       COUNT(*)                         AS orders_count,
       SUM(total_amount)                AS revenue
FROM orders
WHERE status <> 'Cancelled'
GROUP BY sales_month
ORDER BY sales_month;
/* Sample output:
| sales_month | orders_count | revenue  |
|-------------|--------------|----------|
| 2026-01     | 3            | 79891.00 |
| 2026-02     | 3            | 11242.00 |
| 2026-03     | 2            | 10994.00 |
| 2026-04     | 3            | 16393.00 |
| 2026-05     | 3            | 27393.00 |
| 2026-06     | 2            | 58594.00 |
| 2026-07     | 2            | 13796.00 |
| 2026-08     | 2            | 5344.00  |
... (11 rows in total, first 8 shown)
*/

-- Q14. Revenue by category (4-table JOIN, GROUP BY, SUM)
SELECT c.category_name,
       SUM(oi.quantity)   AS units_sold,
       SUM(oi.line_total) AS revenue
FROM order_items oi
INNER JOIN orders     o ON o.order_id    = oi.order_id
INNER JOIN products   p ON p.product_id  = oi.product_id
INNER JOIN categories c ON c.category_id = p.category_id
WHERE o.status <> 'Cancelled'
GROUP BY c.category_id, c.category_name
ORDER BY revenue DESC, c.category_name;
/* Sample output:
| category_name          | units_sold | revenue   |
|------------------------|------------|-----------|
| Computers & Laptops    | 13         | 139087.00 |
| Mobiles & Accessories  | 16         | 94084.00  |
| Fashion                | 18         | 19382.00  |
| Home & Kitchen         | 4          | 18596.00  |
| Electronics            | 4          | 9496.00   |
| Sports & Fitness       | 7          | 8193.00   |
| Beauty & Personal Care | 9          | 3041.00   |
| Books                  | 7          | 2993.00   |
*/

-- Q15. Top 5 best-selling products by units sold (GROUP BY, ORDER BY, LIMIT)
SELECT p.product_id, p.product_name,
       SUM(oi.quantity)   AS units_sold,
       SUM(oi.line_total) AS revenue
FROM order_items oi
INNER JOIN orders   o ON o.order_id   = oi.order_id
INNER JOIN products p ON p.product_id = oi.product_id
WHERE o.status <> 'Cancelled'
GROUP BY p.product_id, p.product_name
ORDER BY units_sold DESC, p.product_name
LIMIT 5;
/* Sample output:
| product_id | product_name         | units_sold | revenue |
|------------|----------------------|------------|---------|
| 14         | Men's Cotton T-Shirt | 7          | 3493.00 |
| 3          | Phone Charger 33W    | 7          | 5593.00 |
| 8          | Wireless Mouse       | 6          | 3594.00 |
| 15         | Women's Kurti        | 6          | 5394.00 |
| 23         | Face Wash 100ml      | 5          | 1245.00 |
*/

-- Q16. Top 5 customers by total spending
SELECT c.customer_id, CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
       COUNT(o.order_id)  AS orders_placed,
       SUM(o.total_amount) AS total_spent
FROM customers c
INNER JOIN orders o ON o.customer_id = c.customer_id
WHERE o.status <> 'Cancelled'
GROUP BY c.customer_id, c.first_name, c.last_name
ORDER BY total_spent DESC, c.customer_id
LIMIT 5;
/* Sample output:
| customer_id | customer_name  | orders_placed | total_spent |
|-------------|----------------|---------------|-------------|
| 2           | Priya Deshmukh | 3             | 86594.00    |
| 13          | Siddharth Rao  | 2             | 56996.00    |
| 1           | Aarav Sharma   | 3             | 36295.00    |
| 11          | Aditya Joshi   | 2             | 22496.00    |
| 7           | Karthik Reddy  | 2             | 20695.00    |
*/

-- Q17. Customers who spent more than 20,000 (HAVING)
SELECT c.customer_id, CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
       SUM(o.total_amount) AS total_spent
FROM customers c
INNER JOIN orders o ON o.customer_id = c.customer_id
WHERE o.status <> 'Cancelled'
GROUP BY c.customer_id, c.first_name, c.last_name
HAVING SUM(o.total_amount) > 20000
ORDER BY total_spent DESC, c.customer_id;
/* Sample output:
| customer_id | customer_name  | total_spent |
|-------------|----------------|-------------|
| 2           | Priya Deshmukh | 86594.00    |
| 13          | Siddharth Rao  | 56996.00    |
| 1           | Aarav Sharma   | 36295.00    |
| 11          | Aditya Joshi   | 22496.00    |
| 7           | Karthik Reddy  | 20695.00    |
*/

-- Q18. Categories that have at least 3 products (HAVING with COUNT)
SELECT c.category_name, COUNT(p.product_id) AS total_products
FROM categories c
INNER JOIN products p ON p.category_id = c.category_id
GROUP BY c.category_id, c.category_name
HAVING COUNT(p.product_id) >= 3
ORDER BY total_products DESC, c.category_name;
/* Sample output:
| category_name         | total_products |
|-----------------------|----------------|
| Computers & Laptops   | 4              |
| Fashion               | 4              |
| Electronics           | 3              |
| Home & Kitchen        | 3              |
| Mobiles & Accessories | 3              |
| Sports & Fitness      | 3              |
*/

-- Q19. Products priced above the average product price (scalar subquery)
SELECT product_id, product_name, price
FROM products
WHERE price > (SELECT AVG(price) FROM products)
ORDER BY price DESC, product_id;
/* Sample output:
| product_id | product_name         | price    |
|------------|----------------------|----------|
| 7          | Laptop Pro 15        | 54999.00 |
| 6          | LED Smart TV 43 inch | 27999.00 |
| 1          | Smartphone X12       | 18999.00 |
| 10         | 1TB Portable SSD     | 6499.00  |
| 11         | Air Fryer 4L         | 5999.00  |
*/

-- Q20. Orders larger than the average order value (subquery in WHERE)
SELECT order_id, customer_id, DATE(order_date) AS order_day, status, total_amount
FROM orders
WHERE status <> 'Cancelled'
  AND total_amount > (SELECT AVG(total_amount) FROM orders WHERE status <> 'Cancelled')
ORDER BY total_amount DESC, order_id;
/* Sample output:
| order_id | customer_id | order_day  | status    | total_amount |
|----------|-------------|------------|-----------|--------------|
| 2        | 2           | 2026-01-12 | Delivered | 55598.00     |
| 16       | 13          | 2026-06-08 | Delivered | 54999.00     |
| 13       | 11          | 2026-05-06 | Delivered | 21498.00     |
| 28       | 2           | 2026-10-29 | Confirmed | 21498.00     |
| 1        | 1           | 2026-01-05 | Delivered | 19798.00     |
| 23       | 7           | 2026-09-05 | Delivered | 18999.00     |
| 24       | 1           | 2026-09-18 | Delivered | 12998.00     |
*/

-- Q21. Customers who bought something from Electronics (correlated EXISTS subquery)
SELECT c.customer_id, CONCAT(c.first_name, ' ', c.last_name) AS customer_name, c.city
FROM customers c
WHERE EXISTS (
    SELECT 1
    FROM orders o
    INNER JOIN order_items oi ON oi.order_id    = o.order_id
    INNER JOIN products    p  ON p.product_id   = oi.product_id
    INNER JOIN categories  cat ON cat.category_id = p.category_id
    WHERE o.customer_id = c.customer_id
      AND o.status <> 'Cancelled'
      AND cat.category_name = 'Electronics'
)
ORDER BY c.customer_id;
/* Sample output:
| customer_id | customer_name | city   |
|-------------|---------------|--------|
| 1           | Aarav Sharma  | Mumbai |
| 12          | Neha Bansal   | Delhi  |
*/

-- Q22. Products at or below their reorder level (JOIN + column comparison)
SELECT p.product_id, p.product_name, i.quantity_in_stock, i.reorder_level
FROM products p
INNER JOIN inventory i ON i.product_id = p.product_id
WHERE i.quantity_in_stock <= i.reorder_level
ORDER BY i.quantity_in_stock, p.product_id;
/* Sample output:
| product_id | product_name         | quantity_in_stock | reorder_level |
|------------|----------------------|-------------------|---------------|
| 10         | 1TB Portable SSD     | 0                 | 6             |
| 7          | Laptop Pro 15        | 3                 | 5             |
| 1          | Smartphone X12       | 4                 | 8             |
| 2          | Wireless Earbuds Pro | 6                 | 15            |
| 5          | Smart Watch Fit      | 7                 | 8             |
*/

-- Q23. Collected payments by method with share of total (GROUP BY + subquery)
SELECT payment_method,
       COUNT(*)    AS payments,
       SUM(amount) AS amount_collected,
       ROUND(SUM(amount) * 100.0 /
             (SELECT SUM(amount) FROM payments WHERE payment_status = 'Completed'), 2) AS share_pct
FROM payments
WHERE payment_status = 'Completed'
GROUP BY payment_method
ORDER BY amount_collected DESC, payment_method;
/* Sample output:
| payment_method   | payments | amount_collected | share_pct |
|------------------|----------|------------------|-----------|
| Credit Card      | 6        | 101189.00        | 34.99     |
| UPI              | 12       | 87616.00         | 30.30     |
| Net Banking      | 2        | 64297.00         | 22.23     |
| Debit Card       | 5        | 26638.00         | 9.21      |
| Cash on Delivery | 3        | 9438.00          | 3.26      |
*/

-- Q24. Order status summary with percentage (GROUP BY + subquery)
SELECT status,
       COUNT(*)          AS orders_count,
       ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM orders), 2) AS pct_of_orders,
       SUM(total_amount) AS order_value
FROM orders
GROUP BY status
ORDER BY orders_count DESC, status;
/* Sample output:
| status    | orders_count | pct_of_orders | order_value |
|-----------|--------------|---------------|-------------|
| Delivered | 22           | 64.71         | 255644.00   |
| Confirmed | 4            | 11.76         | 25839.00    |
| Cancelled | 3            | 8.82          | 63995.00    |
| Shipped   | 3            | 8.82          | 10392.00    |
| Pending   | 2            | 5.88          | 2997.00     |
*/

-- Q25. Rank customers by spending (window function RANK, MySQL 8.0)
SELECT RANK() OVER (ORDER BY SUM(o.total_amount) DESC) AS spending_rank,
       CONCAT(c.first_name, ' ', c.last_name)          AS customer_name,
       SUM(o.total_amount)                             AS total_spent
FROM customers c
INNER JOIN orders o ON o.customer_id = c.customer_id
WHERE o.status <> 'Cancelled'
GROUP BY c.customer_id, c.first_name, c.last_name
ORDER BY spending_rank, c.customer_id;
/* Sample output:
| spending_rank | customer_name   | total_spent |
|---------------|-----------------|-------------|
| 1             | Priya Deshmukh  | 86594.00    |
| 2             | Siddharth Rao   | 56996.00    |
| 3             | Aarav Sharma    | 36295.00    |
| 4             | Aditya Joshi    | 22496.00    |
| 5             | Karthik Reddy   | 20695.00    |
| 6             | Ananya Iyer     | 12896.00    |
| 7             | Pooja Mehta     | 9298.00     |
| 8             | Sneha Kulkarni  | 9091.00     |
... (16 rows in total, first 8 shown)
*/
