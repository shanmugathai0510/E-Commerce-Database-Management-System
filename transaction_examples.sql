-- ============================================================================
-- FILE    : transaction_examples.sql
-- PURPOSE : COMMIT, ROLLBACK and SAVEPOINT examples with the stock triggers.
-- RUN     : LAST. These examples CHANGE data. To get the original data back,
--           run database.sql -> sample_data.sql -> views.sql ->
--           procedures_triggers.sql again.
--
-- Expected stock numbers below assume the 4 example CALLs at the end of
-- procedures_triggers.sql were run once (product 8 stock = 58 at the start).
-- If you skipped those CALLs, subtract 2 from every product-8 number.
-- Run the file in one session (mysql client or Workbench) because it uses
-- user variables such as @order_a.
-- ============================================================================

USE ecommerce_db;

-- ============================================================================
-- EXAMPLE 1 : COMMIT - place an order manually, then make it permanent
-- ============================================================================
SELECT quantity_in_stock AS stock_before FROM inventory WHERE product_id = 8;   -- expected 58

START TRANSACTION;

INSERT INTO orders (customer_id, status, total_amount, shipping_city)
VALUES (4, 'Confirmed', 1797.00, 'Nagpur');
SET @order_a = LAST_INSERT_ID();

-- Triggers check the stock and reduce it automatically (do NOT update inventory by hand)
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (@order_a, 8, 3, 599.00);

INSERT INTO payments (order_id, payment_method, amount, payment_status, transaction_ref)
VALUES (@order_a, 'UPI', 1797.00, 'Completed', CONCAT('TXN', LPAD(@order_a, 8, '0')));

COMMIT;   -- all three inserts are now permanent

SELECT quantity_in_stock AS stock_after_commit FROM inventory WHERE product_id = 8;   -- expected 55

-- ============================================================================
-- EXAMPLE 2 : ROLLBACK - undo a mistake
-- A wrong UPDATE raises ALL Books prices by 10 %. We notice and roll back.
-- ============================================================================
SELECT product_id, product_name, price FROM products WHERE category_id = 6;   -- 449.00 and 399.00

START TRANSACTION;

UPDATE products SET price = ROUND(price * 1.10, 2) WHERE category_id = 6;     -- the mistake

SELECT product_id, product_name, price FROM products WHERE category_id = 6;   -- 493.90 and 438.90 (inside the transaction)

ROLLBACK;  -- undo the update

SELECT product_id, product_name, price FROM products WHERE category_id = 6;   -- back to 449.00 and 399.00

-- ============================================================================
-- EXAMPLE 3 : SAVEPOINT - undo only PART of a transaction
-- Customer 5 starts an order with 2 items. The second item is removed by
-- rolling back to a savepoint; the first item is kept and committed.
-- ============================================================================
START TRANSACTION;

INSERT INTO orders (customer_id, status, total_amount, shipping_city)
VALUES (5, 'Pending', 0.00, 'Delhi');
SET @order_b = LAST_INSERT_ID();
SAVEPOINT sp_order_created;

INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (@order_b, 14, 2, 499.00);                 -- 2 T-shirts, stock 80 -> 78
SAVEPOINT sp_first_item;

INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (@order_b, 18, 1, 449.00);                 -- 1 SQL book, stock 90 -> 89

SELECT product_id, quantity_in_stock FROM inventory WHERE product_id IN (14, 18);   -- 78 and 89

-- Customer removes the book: undo everything done after sp_first_item
ROLLBACK TO SAVEPOINT sp_first_item;

SELECT product_id, quantity_in_stock FROM inventory WHERE product_id IN (14, 18);   -- 78 and 90 (book stock came back)

-- Finish the order with the remaining item
UPDATE orders SET total_amount = 998.00, status = 'Confirmed' WHERE order_id = @order_b;
INSERT INTO payments (order_id, payment_method, amount, payment_status, transaction_ref)
VALUES (@order_b, 'Debit Card', 998.00, 'Completed', CONCAT('TXN', LPAD(@order_b, 8, '0')));

COMMIT;

SELECT order_id, product_name, quantity, line_total, order_status
FROM vw_order_details WHERE order_id = @order_b;   -- only the 2 T-shirts remain

-- ============================================================================
-- EXAMPLE 4 : Cancel an order - stock is restored ONLY ONCE
-- Cancel the order from Example 1 and refund its payment in one transaction.
-- ============================================================================
START TRANSACTION;

UPDATE orders   SET status = 'Cancelled' WHERE order_id = @order_a;   -- trigger restores 3 units
UPDATE payments SET payment_status = 'Refunded'
WHERE order_id = @order_a AND payment_status = 'Completed';

COMMIT;

SELECT quantity_in_stock AS stock_after_cancel FROM inventory WHERE product_id = 8;   -- expected 58
SELECT order_id, status, stock_restored FROM orders WHERE order_id = @order_a;        -- Cancelled, 1

-- Run the same cancel again: nothing happens, stock is NOT restored twice
UPDATE orders SET status = 'Cancelled' WHERE order_id = @order_a;
SELECT quantity_in_stock AS stock_after_second_cancel FROM inventory WHERE product_id = 8;   -- still 58

-- Re-opening a cancelled order is blocked by the trigger. Un-comment to see
-- the error (it stops the script in the mysql client, so it is commented out):
-- UPDATE orders SET status = 'Pending' WHERE order_id = @order_a;
-- ERROR 1644 (45000): A cancelled order cannot be re-opened. Place a new order instead

-- ============================================================================
-- EXAMPLE 5 : A failed order leaves no partial data (procedure + ROLLBACK)
-- ============================================================================
SELECT COUNT(*) INTO @orders_before FROM orders;
SELECT quantity_in_stock AS smartphone_stock_before FROM inventory WHERE product_id = 1;   -- 4

CALL sp_place_order(2, 1, 10, 'Credit Card', NULL, @new_order_id, @msg);
SELECT @new_order_id AS order_id, @msg AS message;
-- expected: NULL | FAILED: Insufficient stock. Available = 4, requested = 10

SELECT COUNT(*) AS orders_after, @orders_before AS orders_before FROM orders;   -- same number
SELECT quantity_in_stock AS smartphone_stock_after FROM inventory WHERE product_id = 1;    -- still 4

-- Trigger 1 on its own: inserting an item with too much stock is rejected.
-- Un-comment to see the error (stops the script, so it is commented out):
-- START TRANSACTION;
-- INSERT INTO orders (customer_id, status, total_amount, shipping_city) VALUES (2, 'Pending', 0.00, 'Pune');
-- INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES (LAST_INSERT_ID(), 1, 10, 18999.00);
-- ERROR 1644 (45000): Order item rejected: insufficient stock. Available = 4, requested = 10
-- ROLLBACK;
