# E-Commerce Database Management System (MySQL 8.0)

A complete, beginner-friendly relational database project for an online store, written **only in MySQL SQL**
(no application code). It covers schema design, constraints, sample data, 25 analytical queries, views,
a stored procedure, triggers, transactions and 10 business questions.

> Built as a portfolio project for SQL Developer / Database Developer roles.

---

## 1. What this project demonstrates

| Skill | Where |
|---|---|
| Normalised schema design (7 tables, 3NF) | `database.sql` |
| PRIMARY KEY, FOREIGN KEY, UNIQUE, NOT NULL, DEFAULT, CHECK | `database.sql` |
| Generated column (`line_total = quantity * unit_price`) and indexes | `database.sql` |
| Realistic data with consistent relationships | `sample_data.sql` |
| SELECT, WHERE, JOIN, GROUP BY, HAVING, subqueries, aggregates, window function | `queries.sql` |
| Views | `views.sql` |
| Stored procedure with validation and transaction handling | `procedures_triggers.sql` |
| Triggers (stock check, stock reduction, one-time stock restore) | `procedures_triggers.sql` |
| COMMIT, ROLLBACK, SAVEPOINT | `transaction_examples.sql` |
| Business problem solving with SQL | `business_questions.sql` |

## 2. Files

| File | Purpose |
|---|---|
| `database.sql` | Creates database `ecommerce_db`, 7 tables, constraints, indexes |
| `sample_data.sql` | 8 categories, 24 products, 24 inventory rows, 20 customers, 34 orders, 58 order items, 34 payments |
| `views.sql` | `vw_order_details`, `vw_inventory_status` + usage examples |
| `procedures_triggers.sql` | `sp_place_order` + 3 triggers + example calls |
| `queries.sql` | 25 queries with sample outputs |
| `business_questions.sql` | 10 business questions with SQL answers and sample outputs |
| `transaction_examples.sql` | COMMIT / ROLLBACK / SAVEPOINT / cancel-once examples |
| `README.md` | This document |

## 3. Database design

### Tables

| Table | Description | Key columns |
|---|---|---|
| `customers` | Registered buyers | PK `customer_id`; UNIQUE `email`, `phone` |
| `categories` | Product groups | PK `category_id`; UNIQUE `category_name` |
| `products` | Items for sale | PK `product_id`; FK `category_id`; UNIQUE `sku`; CHECK `price > 0`, `cost_price <= price` |
| `inventory` | Current stock, 1 row per product | PK `inventory_id`; FK + UNIQUE `product_id`; CHECK `quantity_in_stock >= 0` |
| `orders` | Order header | PK `order_id`; FK `customer_id`; CHECK status in (Pending, Confirmed, Shipped, Delivered, Cancelled); `stock_restored` flag |
| `order_items` | Order lines | PK `order_item_id`; FK `order_id`, `product_id`; UNIQUE (`order_id`,`product_id`); CHECK `quantity > 0` |
| `payments` | Payment for an order | PK `payment_id`; FK `order_id`; UNIQUE `transaction_ref`; CHECK method / status / `amount > 0` |

### Relationships

* One **category** has many **products** (1 : N)
* One **product** has exactly one **inventory** row (1 : 1)
* One **customer** places many **orders** (1 : N)
* One **order** has many **order_items** (1 : N); each item points to one **product** (N : 1)
  - `orders` and `products` therefore have a many-to-many relationship, resolved by `order_items`
* One **order** has one or more **payments** (1 : N; the sample data has one each)

### ER diagram

```mermaid
erDiagram
    CATEGORIES ||--o{ PRODUCTS : "has"
    PRODUCTS   ||--|| INVENTORY : "stocked as"
    CUSTOMERS  ||--o{ ORDERS : "places"
    ORDERS     ||--|{ ORDER_ITEMS : "contains"
    PRODUCTS   ||--o{ ORDER_ITEMS : "sold in"
    ORDERS     ||--o{ PAYMENTS : "paid by"

    CUSTOMERS {
        int customer_id PK
        varchar email UK
        varchar phone UK
        varchar city
        varchar state
        date registered_on
        tinyint is_active
    }
    CATEGORIES {
        int category_id PK
        varchar category_name UK
    }
    PRODUCTS {
        int product_id PK
        int category_id FK
        varchar sku UK
        decimal price
        decimal cost_price
    }
    INVENTORY {
        int inventory_id PK
        int product_id FK
        int quantity_in_stock
        int reorder_level
    }
    ORDERS {
        int order_id PK
        int customer_id FK
        datetime order_date
        varchar status
        decimal total_amount
        tinyint stock_restored
    }
    ORDER_ITEMS {
        int order_item_id PK
        int order_id FK
        int product_id FK
        int quantity
        decimal unit_price
        decimal line_total
    }
    PAYMENTS {
        int payment_id PK
        int order_id FK
        varchar payment_method
        decimal amount
        varchar payment_status
        varchar transaction_ref UK
    }
```

Plain-text version (works in any viewer):

```text
 categories 1───< products 1───1 inventory
                     │
                     └──< order_items >───1 orders >───1 customers
                                              │
                                              └──< payments

 1───<  one-to-many        1───1  one-to-one
```

## 4. How stock is kept correct (no duplicate updates)

Inventory is changed in **only two places - the triggers**:

| Event | Trigger | Effect |
|---|---|---|
| `INSERT` into `order_items` | `trg_check_stock_before_order_item` (BEFORE) | Rejects the row if stock is missing or too low |
| `INSERT` into `order_items` | `trg_reduce_stock_after_order_item` (AFTER) | `quantity_in_stock - quantity` |
| `UPDATE orders` to `Cancelled` | `trg_restore_stock_on_cancel` (BEFORE) | Adds the quantities back **once** and sets `stock_restored = 1` |

`sp_place_order` **never runs `UPDATE inventory`**. It validates input, locks the stock row (`SELECT ... FOR UPDATE`),
inserts the order, item and payment, and commits. Stock therefore cannot be reduced twice.

"Only once" for cancellations is guaranteed by three conditions in the trigger: new status is `Cancelled`,
old status is *not* `Cancelled`, and `stock_restored = 0`. Re-opening a cancelled order and cancelling a delivered
order are blocked with an error.

## 5. Execution steps

Requirements: **MySQL 8.0.16 or newer** (CHECK constraints are enforced from 8.0.16) and the `mysql` client or MySQL Workbench.

### Option A - mysql command line

```bash
cd E-Commerce-Database-Management-System
mysql -u root -p
```

Then, inside the `mysql>` prompt, run the files **in this order**:

```sql
SOURCE database.sql;
SOURCE sample_data.sql;
SOURCE views.sql;
SOURCE procedures_triggers.sql;
SOURCE queries.sql;
SOURCE business_questions.sql;
SOURCE transaction_examples.sql;   -- changes data, run last
```

### Option B - MySQL Workbench

Open each file with *File > Open SQL Script*, run it with the lightning-bolt button, in the same order.

### Important notes

* **Order matters.** `sample_data.sql` must run *before* `procedures_triggers.sql`, because the sample data already holds
  the final stock numbers; if the triggers existed first, loading historical orders would reduce stock a second time.
* `database.sql` drops and recreates `ecommerce_db`, so you can restart from step 1 at any time.
* `procedures_triggers.sql` and `transaction_examples.sql` **modify data**. Restart from `database.sql` to reset.
* Two lines in `transaction_examples.sql` are commented out on purpose because they raise an error that stops a script.

## 6. Sample outputs

Outputs are for the original sample data (before the data-changing examples).

**Sales KPIs (Q12 - cancelled orders excluded)**

```text
| total_orders | total_revenue | avg_order_value | smallest_order | largest_order |
|--------------|---------------|-----------------|----------------|---------------|
| 31           | 294872.00     | 9512.00         | 998.00         | 55598.00      |
```

**Revenue by category (Q14)**

```text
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
```

**Top 5 customers by spending (Q16)**

```text
| customer_id | customer_name  | orders_placed | total_spent |
|-------------|----------------|---------------|-------------|
| 2           | Priya Deshmukh | 3             | 86594.00    |
| 13          | Siddharth Rao  | 2             | 56996.00    |
| 1           | Aarav Sharma   | 3             | 36295.00    |
| 11          | Aditya Joshi   | 2             | 22496.00    |
| 7           | Karthik Reddy  | 2             | 20695.00    |
```

**Collected payments by method (Q23)**

```text
| payment_method   | payments | amount_collected | share_pct |
|------------------|----------|------------------|-----------|
| Credit Card      | 6        | 101189.00        | 34.99     |
| UPI              | 12       | 87616.00         | 30.30     |
| Net Banking      | 2        | 64297.00         | 22.23     |
| Debit Card       | 5        | 26638.00         | 9.21      |
| Cash on Delivery | 3        | 9438.00          | 3.26      |
```

**Products to restock (B3)**

```text
| product_id | product_name         | quantity_in_stock | reorder_level | units_to_order | estimated_purchase_cost |
|------------|----------------------|-------------------|---------------|----------------|-------------------------|
| 7          | Laptop Pro 15        | 3                 | 5             | 7              | 329000.00               |
| 1          | Smartphone X12       | 4                 | 8             | 12             | 186000.00               |
| 10         | 1TB Portable SSD     | 0                 | 6             | 12             | 57600.00                |
| 2          | Wireless Earbuds Pro | 6                 | 15            | 24             | 36000.00                |
| 5          | Smart Watch Fit      | 7                 | 8             | 9              | 20700.00                |
```

**Gross profit by category (B4)**

```text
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
```

**Inventory status summary (from `vw_inventory_status`)**

```text
| stock_status | products |
|--------------|----------|
| In Stock     | 19       |
| Low Stock    | 4        |
| Out of Stock | 1        |
```

**Stored procedure calls** (expected results, derived from the sample data - see `procedures_triggers.sql`)

```text
CALL sp_place_order(1, 8, 2, 'UPI', NULL, @id, @msg);        -> SUCCESS: Order #35 placed. Total = 1198.00
CALL sp_place_order(2, 1, 10, 'Credit Card', NULL, @id, @msg); -> FAILED: Insufficient stock. Available = 4, requested = 10
CALL sp_place_order(20, 8, 1, 'UPI', NULL, @id, @msg);       -> FAILED: Customer not found or inactive
CALL sp_place_order(3, 8, 1, 'Bitcoin', NULL, @id, @msg);    -> FAILED: Invalid payment method
```

More outputs are written as comments directly under every query in `queries.sql`, `business_questions.sql` and `views.sql`.

## 7. Testing status (please read)

This project was prepared in an environment **without a MySQL server**, so the following is what was and was not verified:

| Item | Status |
|---|---|
| `database.sql` structure, constraints, `sample_data.sql` | Loaded and checked in a **SQLite stand-in** (FK integrity, order totals = item totals = payment amounts, constraint rejections). Not executed on MySQL. |
| 25 queries, 10 business questions, view SELECTs | Executed in the SQLite stand-in; the sample outputs come from that run. Not executed on MySQL. |
| `CREATE VIEW` statements, `sp_place_order`, 3 triggers, `transaction_examples.sql` | **Not executed.** Reviewed by hand against MySQL 8.0 syntax only. Expected results in comments are derived from the sample data. |

**Please run the files on your own MySQL 8.0 server in the order above before adding this to your resume.**
If any statement errors, the message will show the file and line - the code is short and commented, so fixes are quick,
and being able to debug it is itself good interview practice.

## 8. Interview talking points

* Why `orders` and `order_items` are separate tables (1NF/3NF, many-to-many resolution).
* Why `unit_price` is copied into `order_items` (historical prices must not change).
* Why triggers own inventory updates and the procedure only validates (single source of truth, no double updates).
* Why `SELECT ... FOR UPDATE` is used (prevents two buyers taking the last unit at the same time).
* Why `stock_restored` exists (idempotent cancellation) and why a BEFORE trigger was used (an AFTER trigger cannot modify its own table).
* Difference between `ROLLBACK` and `ROLLBACK TO SAVEPOINT`.

## 9. Resume summary (copy and adapt)

**E-Commerce Database Management System | MySQL 8.0**
* Designed a 7-table normalised schema with PK/FK, UNIQUE, CHECK and DEFAULT constraints, a generated column and indexes.
* Wrote 35 analytical queries (joins, subqueries, HAVING, window functions) for sales, inventory, profit and customer reports.
* Built a transactional stored procedure and 3 triggers to validate stock, reduce inventory and restore it exactly once on cancellation.
* Created reporting views and demonstrated COMMIT, ROLLBACK and SAVEPOINT handling.
