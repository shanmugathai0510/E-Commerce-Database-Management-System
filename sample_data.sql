-- ============================================================================
-- FILE    : sample_data.sql
-- PURPOSE : Inserts realistic sample data (8 categories, 24 products,
--           20 customers, 34 orders, matching order items and payments).
-- RUN     : SECOND (after database.sql, before procedures_triggers.sql).
-- NOTE    : inventory holds the CURRENT stock after all historical sales
--           (and after stock of cancelled orders was restored).
--           The stock triggers do not exist yet while this file runs, so
--           the historical order_items inserts do NOT change inventory.
--           The DROP TRIGGER lines below make a re-run safe as well.
-- ============================================================================

USE ecommerce_db;

DROP TRIGGER IF EXISTS trg_check_stock_before_order_item;
DROP TRIGGER IF EXISTS trg_reduce_stock_after_order_item;
DROP TRIGGER IF EXISTS trg_restore_stock_on_cancel;

START TRANSACTION;

-- 1. categories
INSERT INTO categories (category_name, description) VALUES
  ('Electronics', 'TVs, speakers, wearables and gadgets'),
  ('Mobiles & Accessories', 'Smartphones, earbuds and chargers'),
  ('Computers & Laptops', 'Laptops, storage and computer peripherals'),
  ('Home & Kitchen', 'Kitchen appliances and cookware'),
  ('Fashion', 'Clothing and footwear for everyday wear'),
  ('Books', 'Technical and academic books'),
  ('Sports & Fitness', 'Fitness equipment and sports gear'),
  ('Beauty & Personal Care', 'Skin care and grooming products');

-- 2. products (price and cost_price in INR)
INSERT INTO products (category_id, product_name, sku, price, cost_price) VALUES
  (2, 'Smartphone X12', 'MB-001', 18999.00, 15500.00),
  (2, 'Wireless Earbuds Pro', 'MB-002', 2499.00, 1500.00),
  (2, 'Phone Charger 33W', 'MB-003', 799.00, 400.00),
  (1, 'Bluetooth Speaker Mini', 'EL-001', 1999.00, 1200.00),
  (1, 'Smart Watch Fit', 'EL-002', 3499.00, 2300.00),
  (1, 'LED Smart TV 43 inch', 'EL-003', 27999.00, 23000.00),
  (3, 'Laptop Pro 15', 'CL-001', 54999.00, 47000.00),
  (3, 'Wireless Mouse', 'CL-002', 599.00, 300.00),
  (3, 'Mechanical Keyboard', 'CL-003', 2999.00, 1800.00),
  (3, '1TB Portable SSD', 'CL-004', 6499.00, 4800.00),
  (4, 'Air Fryer 4L', 'HK-001', 5999.00, 4000.00),
  (4, 'Mixer Grinder 750W', 'HK-002', 3299.00, 2300.00),
  (4, 'Non-Stick Cookware Set', 'HK-003', 2499.00, 1500.00),
  (5, 'Men''s Cotton T-Shirt', 'FA-001', 499.00, 250.00),
  (5, 'Women''s Kurti', 'FA-002', 899.00, 450.00),
  (5, 'Running Shoes', 'FA-003', 2999.00, 1700.00),
  (5, 'Denim Jeans', 'FA-004', 1499.00, 800.00),
  (6, 'SQL Mastery Guide', 'BK-001', 449.00, 250.00),
  (6, 'Data Structures in C', 'BK-002', 399.00, 220.00),
  (7, 'Yoga Mat 6mm', 'SP-001', 699.00, 350.00),
  (7, 'Dumbbell Set 10kg', 'SP-002', 1799.00, 1100.00),
  (7, 'Badminton Racket Pair', 'SP-003', 1299.00, 700.00),
  (8, 'Face Wash 100ml', 'BT-001', 249.00, 120.00),
  (8, 'Moisturizer SPF 30', 'BT-002', 449.00, 220.00);

-- 3. inventory (one row per product; current stock + reorder level)
INSERT INTO inventory (product_id, quantity_in_stock, reorder_level) VALUES
  (1, 4, 8),
  (2, 6, 15),
  (3, 70, 20),
  (4, 35, 10),
  (5, 7, 8),
  (6, 12, 5),
  (7, 3, 5),
  (8, 60, 20),
  (9, 25, 10),
  (10, 0, 6),
  (11, 18, 6),
  (12, 22, 8),
  (13, 40, 10),
  (14, 80, 30),
  (15, 55, 25),
  (16, 30, 10),
  (17, 45, 20),
  (18, 90, 20),
  (19, 75, 20),
  (20, 48, 15),
  (21, 20, 8),
  (22, 33, 10),
  (23, 100, 40),
  (24, 65, 25);

-- 4. customers (customer 20 is inactive; customers 19 and 20 have no orders)
INSERT INTO customers (first_name, last_name, email, phone, city, state, registered_on, is_active) VALUES
  ('Aarav', 'Sharma', 'aarav.sharma@example.com', '9876500001', 'Mumbai', 'Maharashtra', '2024-03-12', 1),
  ('Priya', 'Deshmukh', 'priya.deshmukh@example.com', '9876500002', 'Pune', 'Maharashtra', '2024-05-20', 1),
  ('Rohan', 'Patil', 'rohan.patil@example.com', '9876500003', 'Nashik', 'Maharashtra', '2024-08-02', 1),
  ('Sneha', 'Kulkarni', 'sneha.kulkarni@example.com', '9876500004', 'Nagpur', 'Maharashtra', '2024-11-15', 1),
  ('Vikram', 'Singh', 'vikram.singh@example.com', '9876500005', 'Delhi', 'Delhi', '2025-01-10', 1),
  ('Ananya', 'Iyer', 'ananya.iyer@example.com', '9876500006', 'Chennai', 'Tamil Nadu', '2025-02-18', 1),
  ('Karthik', 'Reddy', 'karthik.reddy@example.com', '9876500007', 'Hyderabad', 'Telangana', '2025-03-05', 1),
  ('Meera', 'Nair', 'meera.nair@example.com', '9876500008', 'Bengaluru', 'Karnataka', '2025-04-22', 1),
  ('Rahul', 'Verma', 'rahul.verma@example.com', '9876500009', 'Jaipur', 'Rajasthan', '2025-05-30', 1),
  ('Isha', 'Gupta', 'isha.gupta@example.com', '9876500010', 'Ahmedabad', 'Gujarat', '2025-06-14', 1),
  ('Aditya', 'Joshi', 'aditya.joshi@example.com', '9876500011', 'Pune', 'Maharashtra', '2025-07-08', 1),
  ('Neha', 'Bansal', 'neha.bansal@example.com', '9876500012', 'Delhi', 'Delhi', '2025-08-19', 1),
  ('Siddharth', 'Rao', 'siddharth.rao@example.com', '9876500013', 'Bengaluru', 'Karnataka', '2025-09-25', 1),
  ('Pooja', 'Mehta', 'pooja.mehta@example.com', '9876500014', 'Mumbai', 'Maharashtra', '2025-10-11', 1),
  ('Arjun', 'Das', 'arjun.das@example.com', '9876500015', 'Kolkata', 'West Bengal', '2025-12-01', 1),
  ('Kavya', 'Menon', 'kavya.menon@example.com', '9876500016', 'Chennai', 'Tamil Nadu', '2026-01-09', 1),
  ('Manish', 'Tiwari', 'manish.tiwari@example.com', '9876500017', 'Nagpur', 'Maharashtra', '2026-02-14', 1),
  ('Divya', 'Choudhary', 'divya.choudhary@example.com', '9876500018', 'Jaipur', 'Rajasthan', '2026-03-21', 1),
  ('Harsh', 'Agarwal', 'harsh.agarwal@example.com', '9876500019', 'Hyderabad', 'Telangana', '2026-05-17', 1),
  ('Tanvi', 'Shah', 'tanvi.shah@example.com', '9876500020', 'Ahmedabad', 'Gujarat', '2026-06-02', 0);

-- 5. orders (cancelled orders already have stock_restored = 1)
INSERT INTO orders (customer_id, order_date, status, total_amount, shipping_city, stock_restored) VALUES
  (1, '2026-01-05 10:15:00', 'Delivered', 19798.00, 'Mumbai', 0),
  (2, '2026-01-12 14:30:00', 'Delivered', 55598.00, 'Pune', 0),
  (3, '2026-01-20 09:45:00', 'Delivered', 4495.00, 'Nashik', 0),
  (4, '2026-02-02 18:20:00', 'Delivered', 5496.00, 'Nagpur', 0),
  (5, '2026-02-14 11:00:00', 'Delivered', 2247.00, 'Delhi', 0),
  (1, '2026-02-25 16:10:00', 'Delivered', 3499.00, 'Mumbai', 0),
  (6, '2026-03-03 13:05:00', 'Delivered', 9298.00, 'Chennai', 0),
  (7, '2026-03-15 20:40:00', 'Delivered', 1696.00, 'Hyderabad', 0),
  (8, '2026-03-28 12:25:00', 'Cancelled', 54999.00, 'Bengaluru', 1),
  (9, '2026-04-04 10:30:00', 'Delivered', 3698.00, 'Jaipur', 0),
  (2, '2026-04-18 15:15:00', 'Delivered', 9498.00, 'Pune', 0),
  (10, '2026-04-27 17:50:00', 'Delivered', 3197.00, 'Ahmedabad', 0),
  (11, '2026-05-06 09:20:00', 'Delivered', 21498.00, 'Pune', 0),
  (12, '2026-05-19 19:35:00', 'Delivered', 3998.00, 'Delhi', 0),
  (3, '2026-05-30 11:45:00', 'Delivered', 1897.00, 'Nashik', 0),
  (13, '2026-06-08 14:00:00', 'Delivered', 54999.00, 'Bengaluru', 0),
  (4, '2026-06-21 10:10:00', 'Delivered', 3595.00, 'Nagpur', 0),
  (14, '2026-07-02 16:45:00', 'Delivered', 9298.00, 'Mumbai', 0),
  (5, '2026-07-15 12:30:00', 'Delivered', 4498.00, 'Delhi', 0),
  (15, '2026-07-29 18:05:00', 'Cancelled', 5998.00, 'Kolkata', 1),
  (6, '2026-08-09 09:55:00', 'Delivered', 3598.00, 'Chennai', 0),
  (16, '2026-08-22 13:40:00', 'Delivered', 1746.00, 'Chennai', 0),
  (7, '2026-09-05 15:25:00', 'Delivered', 18999.00, 'Hyderabad', 0),
  (1, '2026-09-18 11:15:00', 'Delivered', 12998.00, 'Mumbai', 0),
  (17, '2026-10-01 10:00:00', 'Shipped', 4097.00, 'Nagpur', 0),
  (9, '2026-10-12 17:30:00', 'Shipped', 3598.00, 'Jaipur', 0),
  (18, '2026-10-20 14:20:00', 'Shipped', 2697.00, 'Jaipur', 0),
  (2, '2026-10-29 19:10:00', 'Confirmed', 21498.00, 'Pune', 0),
  (10, '2026-11-04 12:05:00', 'Confirmed', 1196.00, 'Ahmedabad', 0),
  (11, '2026-11-10 16:00:00', 'Pending', 998.00, 'Pune', 0),
  (12, '2026-11-15 10:45:00', 'Pending', 1999.00, 'Delhi', 0),
  (8, '2026-11-20 13:30:00', 'Cancelled', 2998.00, 'Bengaluru', 1),
  (13, '2026-11-25 18:15:00', 'Confirmed', 1997.00, 'Bengaluru', 0),
  (5, '2026-11-27 09:35:00', 'Confirmed', 1148.00, 'Delhi', 0);

-- 6. order_items (unit_price = product price at the time of order; line_total is generated)
INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
  (1, 1, 1, 18999.00),
  (1, 3, 1, 799.00),
  (2, 7, 1, 54999.00),
  (2, 8, 1, 599.00),
  (3, 14, 3, 499.00),
  (3, 17, 2, 1499.00),
  (4, 2, 2, 2499.00),
  (4, 23, 2, 249.00),
  (5, 15, 2, 899.00),
  (5, 24, 1, 449.00),
  (6, 5, 1, 3499.00),
  (7, 11, 1, 5999.00),
  (7, 12, 1, 3299.00),
  (8, 18, 2, 449.00),
  (8, 19, 2, 399.00),
  (9, 7, 1, 54999.00),
  (10, 16, 1, 2999.00),
  (10, 20, 1, 699.00),
  (11, 10, 1, 6499.00),
  (11, 9, 1, 2999.00),
  (12, 21, 1, 1799.00),
  (12, 20, 2, 699.00),
  (13, 1, 1, 18999.00),
  (13, 2, 1, 2499.00),
  (14, 4, 2, 1999.00),
  (15, 14, 2, 499.00),
  (15, 15, 1, 899.00),
  (16, 7, 1, 54999.00),
  (17, 3, 3, 799.00),
  (17, 8, 2, 599.00),
  (18, 12, 1, 3299.00),
  (18, 11, 1, 5999.00),
  (19, 17, 1, 1499.00),
  (19, 16, 1, 2999.00),
  (20, 5, 1, 3499.00),
  (20, 2, 1, 2499.00),
  (21, 9, 1, 2999.00),
  (21, 8, 1, 599.00),
  (22, 18, 1, 449.00),
  (22, 19, 1, 399.00),
  (22, 24, 2, 449.00),
  (23, 1, 1, 18999.00),
  (24, 10, 2, 6499.00),
  (25, 2, 1, 2499.00),
  (25, 3, 2, 799.00),
  (26, 21, 2, 1799.00),
  (27, 15, 3, 899.00),
  (28, 1, 1, 18999.00),
  (28, 2, 1, 2499.00),
  (29, 23, 3, 249.00),
  (29, 24, 1, 449.00),
  (30, 14, 2, 499.00),
  (31, 4, 1, 1999.00),
  (32, 17, 2, 1499.00),
  (33, 8, 2, 599.00),
  (33, 3, 1, 799.00),
  (34, 18, 1, 449.00),
  (34, 20, 1, 699.00);

-- 7. payments (Completed / Pending / Failed / Refunded)
INSERT INTO payments (order_id, payment_date, payment_method, amount, payment_status, transaction_ref) VALUES
  (1, '2026-01-05 10:20:00', 'UPI', 19798.00, 'Completed', 'TXN00000001'),
  (2, '2026-01-12 14:35:00', 'Credit Card', 55598.00, 'Completed', 'TXN00000002'),
  (3, '2026-01-23 09:45:00', 'Cash on Delivery', 4495.00, 'Completed', NULL),
  (4, '2026-02-02 18:25:00', 'UPI', 5496.00, 'Completed', 'TXN00000004'),
  (5, '2026-02-14 11:05:00', 'Debit Card', 2247.00, 'Completed', 'TXN00000005'),
  (6, '2026-02-25 16:15:00', 'Credit Card', 3499.00, 'Completed', 'TXN00000006'),
  (7, '2026-03-03 13:10:00', 'Net Banking', 9298.00, 'Completed', 'TXN00000007'),
  (8, '2026-03-15 20:45:00', 'UPI', 1696.00, 'Completed', 'TXN00000008'),
  (9, '2026-03-28 12:30:00', 'Credit Card', 54999.00, 'Refunded', 'TXN00000009'),
  (10, '2026-04-04 10:35:00', 'UPI', 3698.00, 'Completed', 'TXN00000010'),
  (11, '2026-04-18 15:20:00', 'Debit Card', 9498.00, 'Completed', 'TXN00000011'),
  (12, '2026-04-30 17:50:00', 'Cash on Delivery', 3197.00, 'Completed', NULL),
  (13, '2026-05-06 09:25:00', 'UPI', 21498.00, 'Completed', 'TXN00000013'),
  (14, '2026-05-19 19:40:00', 'Credit Card', 3998.00, 'Completed', 'TXN00000014'),
  (15, '2026-05-30 11:50:00', 'UPI', 1897.00, 'Completed', 'TXN00000015'),
  (16, '2026-06-08 14:05:00', 'Net Banking', 54999.00, 'Completed', 'TXN00000016'),
  (17, '2026-06-21 10:15:00', 'UPI', 3595.00, 'Completed', 'TXN00000017'),
  (18, '2026-07-02 16:50:00', 'Debit Card', 9298.00, 'Completed', 'TXN00000018'),
  (19, '2026-07-15 12:35:00', 'UPI', 4498.00, 'Completed', 'TXN00000019'),
  (20, '2026-07-29 18:10:00', 'UPI', 5998.00, 'Refunded', 'TXN00000020'),
  (21, '2026-08-09 10:00:00', 'Credit Card', 3598.00, 'Completed', 'TXN00000021'),
  (22, '2026-08-25 13:40:00', 'Cash on Delivery', 1746.00, 'Completed', NULL),
  (23, '2026-09-05 15:30:00', 'UPI', 18999.00, 'Completed', 'TXN00000023'),
  (24, '2026-09-18 11:20:00', 'Credit Card', 12998.00, 'Completed', 'TXN00000024'),
  (25, '2026-10-01 10:05:00', 'UPI', 4097.00, 'Completed', 'TXN00000025'),
  (26, '2026-10-12 17:35:00', 'Debit Card', 3598.00, 'Completed', 'TXN00000026'),
  (27, '2026-10-20 14:20:00', 'Cash on Delivery', 2697.00, 'Pending', NULL),
  (28, '2026-10-29 19:15:00', 'Credit Card', 21498.00, 'Completed', 'TXN00000028'),
  (29, '2026-11-04 12:10:00', 'UPI', 1196.00, 'Completed', 'TXN00000029'),
  (30, '2026-11-10 16:00:00', 'Cash on Delivery', 998.00, 'Pending', NULL),
  (31, '2026-11-15 10:45:00', 'Net Banking', 1999.00, 'Pending', NULL),
  (32, '2026-11-20 13:30:00', 'Cash on Delivery', 2998.00, 'Failed', NULL),
  (33, '2026-11-25 18:20:00', 'Debit Card', 1997.00, 'Completed', 'TXN00000033'),
  (34, '2026-11-27 09:40:00', 'UPI', 1148.00, 'Completed', 'TXN00000034');

COMMIT;

-- Quick row-count check
SELECT 'categories' AS table_name, COUNT(*) AS total_rows FROM categories
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'inventory', COUNT(*) FROM inventory
UNION ALL SELECT 'customers', COUNT(*) FROM customers
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'payments', COUNT(*) FROM payments;
