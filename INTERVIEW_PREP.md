# Cognizant GenC Interview Guide — Explaining This SQL Project

Use this sheet to present **RetailPulse E-Commerce Analytics** confidently in a 2–3 minute technical walkthrough and answer follow-up SQL questions.

---

## 1. Two-Minute Project Pitch (Memorize the Flow)

> "I built **RetailPulse**, an end-to-end e-commerce order, inventory, and customer analytics database in SQL.
> I designed a **3NF-normalized schema** with 7 tables—separating `categories`, `products`, `orders`, `order_items`, `payments`, and an `inventory_audit` table—with primary/foreign keys, `CHECK` constraints, and composite indexes.
>
> To automate business logic at the database layer, I created **3 views** for order profitability, customer lifetime value, and low-stock alerts, along with **3 triggers** that prevent overselling, automatically deduct stock when an order item is placed, and restore stock with an audit trail if an order is cancelled.
>
> Finally, I wrote **12 analytical queries** covering joins, `HAVING`, `EXISTS`/`NOT EXISTS`, CTEs, and window functions like `DENSE_RANK()`, `LAG()` for month-over-month growth, and rolling averages, plus a zero-dependency Python runner that verifies ACID transactions and index usage via `EXPLAIN QUERY PLAN`."

---

## 2. Likely GenC Follow-Up Questions & Direct Answers From Your Code

### Q1: Why did you store `unit_price` in both `products` and `order_items`? Doesn't that violate normalization?
- **Answer:** No—`products.unit_price` is the **current catalog price**, whereas `order_items.unit_price` is the **historical price at the time of purchase**. If a product's price changes next month, past invoices and revenue reports must still reflect what the customer actually paid.

### Q2: How is your database in 3NF?
- **Answer:**
  - **1NF:** All columns are atomic with primary keys (no multi-valued product lists in `orders`).
  - **2NF:** `order_items` splits the M:N relationship between `orders` and `products`, so item quantity depends on `(order_id, product_id)` and not partially on just one key.
  - **3NF:** Category names/descriptions are moved to `categories` so `products` has no transitive dependency (`product_id -> category_id -> category_name`).

### Q3: What is the difference between `WHERE` and `HAVING` in your queries?
- **Answer:** In **Q04**, `WHERE vf.order_status != 'CANCELLED'` filters individual order rows *before* grouping, while `HAVING COUNT(vf.order_id) >= 2` filters customer groups *after* `GROUP BY` aggregation.

### Q4: Why did you use `DENSE_RANK()` instead of `ROW_NUMBER()` or `RANK()` in Q05?
- **Answer:** In **Q05** (top product per category), `DENSE_RANK()` assigns rank `1` to *all* tied top products without skipping subsequent rank numbers, whereas `ROW_NUMBER()` arbitrarily breaks ties and `RANK()` leaves gaps after ties.

### Q5: How do `EXISTS` and `LEFT JOIN` differ in your project?
- **Answer:**
  - In **Q03**, I used `LEFT JOIN ... WHERE right_table.key IS NULL` to find unsold products and customers with zero orders.
  - In **Q08**, I used `EXISTS` and `NOT EXISTS` to check whether a customer purchased `Electronics` but never purchased `Books`—`EXISTS` short-circuits as soon as one matching row is found.

### Q6: How did you ensure data integrity and performance?
- **Answer:**
  - **Integrity:** Foreign keys (`PRAGMA foreign_keys = ON`), `CHECK` constraints (`stock_qty >= 0`, `discount_pct BETWEEN 0 AND 50`), oversell `BEFORE INSERT` trigger, and `BEGIN TRANSACTION / COMMIT / ROLLBACK`.
  - **Performance:** Composite indexes like `idx_orders_customer_date (customer_id, order_date)` verified with `EXPLAIN QUERY PLAN` (`SEARCH orders USING INDEX ...` instead of `SCAN`).

---

## 3. Checklist Before Your Interview

1. Push the folder to a public GitHub repository (see commands below).
2. Pin the repository on your GitHub profile and test `python scripts/run_project.py` once so you can run a live demo if the interviewer asks.
3. Be ready to write any 1 query on paper/whiteboard (especially **Q04**, **Q05**, or **Q06**).
