-- ============================================================================
-- FILE    : procedures_triggers.sql
-- PURPOSE : 1 stored procedure + 3 triggers.
-- RUN     : FOURTH (after sample_data.sql and views.sql).
--
-- DESIGN RULE - NO DUPLICATE INVENTORY UPDATES
--   Inventory is changed ONLY by the triggers:
--     * trg_reduce_stock_after_order_item  -> reduces stock when an item is added
--     * trg_restore_stock_on_cancel        -> restores stock when an order is cancelled
--   The stored procedure sp_place_order only VALIDATES stock and inserts rows.
--   It never runs UPDATE inventory, so stock can never be reduced twice.
-- ============================================================================

USE ecommerce_db;

DROP TRIGGER   IF EXISTS trg_check_stock_before_order_item;
DROP TRIGGER   IF EXISTS trg_reduce_stock_after_order_item;
DROP TRIGGER   IF EXISTS trg_restore_stock_on_cancel;
DROP PROCEDURE IF EXISTS sp_place_order;

DELIMITER $$

-- ----------------------------------------------------------------------------
-- TRIGGER 1 : Check stock BEFORE an order item is inserted
-- If stock is missing or too low, the INSERT is rejected with an error.
-- ----------------------------------------------------------------------------
CREATE TRIGGER trg_check_stock_before_order_item
BEFORE INSERT ON order_items
FOR EACH ROW
BEGIN
    DECLARE v_stock INT DEFAULT NULL;
    DECLARE v_msg   VARCHAR(200);

    SELECT quantity_in_stock INTO v_stock
    FROM inventory
    WHERE product_id = NEW.product_id;

    IF v_stock IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Order item rejected: no inventory record for this product';
    ELSEIF v_stock < NEW.quantity THEN
        SET v_msg = CONCAT('Order item rejected: insufficient stock. Available = ',
                           v_stock, ', requested = ', NEW.quantity);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    END IF;
END$$

-- ----------------------------------------------------------------------------
-- TRIGGER 2 : Reduce stock AFTER an order item is inserted
-- ----------------------------------------------------------------------------
CREATE TRIGGER trg_reduce_stock_after_order_item
AFTER INSERT ON order_items
FOR EACH ROW
BEGIN
    UPDATE inventory
    SET quantity_in_stock = quantity_in_stock - NEW.quantity
    WHERE product_id = NEW.product_id;
END$$

-- ----------------------------------------------------------------------------
-- TRIGGER 3 : Restore stock when an order is cancelled - ONLY ONCE
-- BEFORE UPDATE is used so the trigger can also set orders.stock_restored = 1
-- in the same statement (an AFTER trigger may not modify its own table).
-- Stock is restored only if:  new status = 'Cancelled'
--                        AND  old status <> 'Cancelled'
--                        AND  stock_restored = 0
-- ----------------------------------------------------------------------------
CREATE TRIGGER trg_restore_stock_on_cancel
BEFORE UPDATE ON orders
FOR EACH ROW
BEGIN
    -- Business rules that protect stock accuracy
    IF OLD.status = 'Cancelled' AND NEW.status <> 'Cancelled' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'A cancelled order cannot be re-opened. Place a new order instead';
    END IF;

    IF OLD.status = 'Delivered' AND NEW.status = 'Cancelled' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'A delivered order cannot be cancelled';
    END IF;

    -- Restore stock exactly once
    IF NEW.status = 'Cancelled'
       AND OLD.status <> 'Cancelled'
       AND OLD.stock_restored = 0 THEN

        UPDATE inventory i
        INNER JOIN order_items oi ON oi.product_id = i.product_id
        SET i.quantity_in_stock = i.quantity_in_stock + oi.quantity
        WHERE oi.order_id = OLD.order_id;

        SET NEW.stock_restored = 1;
    END IF;
END$$

-- ----------------------------------------------------------------------------
-- STORED PROCEDURE : sp_place_order
-- Places an order for ONE product with validation and transaction handling.
--
--   IN  p_customer_id     customer placing the order
--   IN  p_product_id      product being bought
--   IN  p_quantity        units wanted (> 0)
--   IN  p_payment_method  Credit Card / Debit Card / UPI / Net Banking /
--                         Cash on Delivery
--   IN  p_shipping_city   NULL = use the customer's city
--   OUT p_order_id        new order id (NULL if the order failed)
--   OUT p_message         'SUCCESS: ...' or 'FAILED: reason'
--
-- Flow: validate inputs -> START TRANSACTION -> lock stock row and check it ->
--       insert order -> insert order item (triggers check and reduce stock) ->
--       insert payment -> COMMIT.   Any SQL error -> ROLLBACK (exit handler).
-- ----------------------------------------------------------------------------
CREATE PROCEDURE sp_place_order(
    IN  p_customer_id     INT,
    IN  p_product_id      INT,
    IN  p_quantity        INT,
    IN  p_payment_method  VARCHAR(20),
    IN  p_shipping_city   VARCHAR(50),
    OUT p_order_id        INT,
    OUT p_message         VARCHAR(255)
)
proc_main: BEGIN
    DECLARE v_price        DECIMAL(10,2) DEFAULT NULL;
    DECLARE v_customer_city VARCHAR(50)  DEFAULT NULL;
    DECLARE v_stock        INT           DEFAULT NULL;
    DECLARE v_total        DECIMAL(12,2);
    DECLARE v_order_id     INT;
    DECLARE v_order_status VARCHAR(15);
    DECLARE v_pay_status   VARCHAR(15);
    DECLARE v_txn_ref      VARCHAR(40);
    DECLARE v_error_text   VARCHAR(200) DEFAULT 'Unknown error';

    -- Any SQL error (including errors raised by the triggers): undo everything
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_error_text = MESSAGE_TEXT;
        ROLLBACK;
        SET p_order_id = NULL;
        SET p_message  = CONCAT('FAILED: ', v_error_text);
    END;

    SET p_order_id = NULL;

    -- Step 1: validate the inputs (nothing is written yet)
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        SET p_message = 'FAILED: Quantity must be greater than 0';
        LEAVE proc_main;
    END IF;

    SELECT city INTO v_customer_city
    FROM customers
    WHERE customer_id = p_customer_id AND is_active = 1;

    IF v_customer_city IS NULL THEN
        SET p_message = 'FAILED: Customer not found or inactive';
        LEAVE proc_main;
    END IF;

    SELECT price INTO v_price
    FROM products
    WHERE product_id = p_product_id AND is_active = 1;

    IF v_price IS NULL THEN
        SET p_message = 'FAILED: Product not found or inactive';
        LEAVE proc_main;
    END IF;

    IF p_payment_method IS NULL OR p_payment_method NOT IN
       ('Credit Card', 'Debit Card', 'UPI', 'Net Banking', 'Cash on Delivery') THEN
        SET p_message = 'FAILED: Invalid payment method';
        LEAVE proc_main;
    END IF;

    -- Step 2: start the transaction
    START TRANSACTION;

    -- Step 3: lock the stock row and validate stock (read only - no update here)
    SELECT quantity_in_stock INTO v_stock
    FROM inventory
    WHERE product_id = p_product_id
    FOR UPDATE;

    IF v_stock IS NULL OR v_stock < p_quantity THEN
        ROLLBACK;
        SET p_message = CONCAT('FAILED: Insufficient stock. Available = ',
                               IFNULL(v_stock, 0), ', requested = ', p_quantity);
        LEAVE proc_main;
    END IF;

    -- Step 4: work out amounts and statuses
    SET v_total = v_price * p_quantity;

    IF p_payment_method = 'Cash on Delivery' THEN
        SET v_order_status = 'Pending';
        SET v_pay_status   = 'Pending';
    ELSE
        SET v_order_status = 'Confirmed';
        SET v_pay_status   = 'Completed';
    END IF;

    -- Step 5: insert the order header
    INSERT INTO orders (customer_id, order_date, status, total_amount, shipping_city)
    VALUES (p_customer_id, NOW(), v_order_status, v_total,
            IFNULL(p_shipping_city, v_customer_city));

    SET v_order_id = LAST_INSERT_ID();

    -- Step 6: insert the order item.
    --         The triggers check stock and then reduce inventory automatically.
    INSERT INTO order_items (order_id, product_id, quantity, unit_price)
    VALUES (v_order_id, p_product_id, p_quantity, v_price);

    -- Step 7: insert the payment
    IF p_payment_method = 'Cash on Delivery' THEN
        SET v_txn_ref = NULL;
    ELSE
        SET v_txn_ref = CONCAT('TXN', LPAD(v_order_id, 8, '0'));
    END IF;

    INSERT INTO payments (order_id, payment_method, amount, payment_status, transaction_ref)
    VALUES (v_order_id, p_payment_method, v_total, v_pay_status, v_txn_ref);

    -- Step 8: everything worked - make it permanent
    COMMIT;

    SET p_order_id = v_order_id;
    SET p_message  = CONCAT('SUCCESS: Order #', v_order_id, ' placed. Total = ', v_total);
END proc_main$$

DELIMITER ;

-- ----------------------------------------------------------------------------
-- Confirm the objects exist
-- ----------------------------------------------------------------------------
SHOW TRIGGERS;
SHOW PROCEDURE STATUS WHERE Db = 'ecommerce_db';

-- ----------------------------------------------------------------------------
-- EXAMPLE CALLS (they change data - run them once, in this order)
-- ----------------------------------------------------------------------------

-- Example 1 (success): customer 1 buys 2 Wireless Mice (product 8) by UPI
CALL sp_place_order(1, 8, 2, 'UPI', NULL, @new_order_id, @msg);
SELECT @new_order_id AS order_id, @msg AS message;

-- Example 2 (fails - not enough stock): only 4 smartphones (product 1) are in stock
CALL sp_place_order(2, 1, 10, 'Credit Card', NULL, @new_order_id, @msg);
SELECT @new_order_id AS order_id, @msg AS message;

-- Example 3 (fails - inactive customer 20)
CALL sp_place_order(20, 8, 1, 'UPI', NULL, @new_order_id, @msg);
SELECT @new_order_id AS order_id, @msg AS message;

-- Example 4 (fails - invalid payment method)
CALL sp_place_order(3, 8, 1, 'Bitcoin', NULL, @new_order_id, @msg);
SELECT @new_order_id AS order_id, @msg AS message;

-- Proof that stock was reduced exactly once (60 before - 2 = 58 expected)
SELECT product_id, product_name, quantity_in_stock
FROM vw_inventory_status
WHERE product_id = 8;
