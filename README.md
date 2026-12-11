# RetailPulse — E-Commerce Order, Inventory & Customer SQL Analytics

A production-style, **3NF-normalized relational database and SQL analytics project** designed to solve real e-commerce business questions: monthly revenue & margin tracking, inventory audit automation, customer lifetime value (LTV) segmentation, payment reconciliation, and query optimization.

> Built to run out-of-the-box on **SQLite 3** (zero external dependencies via Python's built-in `sqlite3`) with ANSI-compliant SQL patterns transferable to **MySQL 8+** and **PostgreSQL**.

---

## Key Features & SQL Concepts Demonstrated

| Category | Implementation in This Project |
| :--- | :--- |
| **Schema & Normalization (3NF)** | 7 normalized tables (`customers`, `categories`, `products`, `orders`, `order_items`, `payments`, `inventory_audit`) with `PK`, `FK`, `UNIQUE`, and `CHECK` constraints |
| **Many-to-Many Resolution** | `order_items` junction table preserving historical `unit_price` at purchase time |
| **Views** | `vw_order_financials`, `vw_customer_ltv`, `vw_low_stock_alerts` |
| **Triggers & Guardrails** | `BEFORE INSERT` oversell check (`RAISE(ABORT, ...)`), `AFTER INSERT` stock deduction + audit log, `AFTER UPDATE` automatic stock restoration on order cancellation |
| **Joins & Set Logic** | `INNER JOIN`, `LEFT JOIN` (catalog/dormant customer audit), `UNION ALL`, `EXISTS` / `NOT EXISTS` |
| **Aggregations & Filtering** | `GROUP BY`, `HAVING`, conditional aggregation (`SUM(CASE WHEN ...)`), `COALESCE` |
| **CTEs & Window Functions** | `DENSE_RANK() OVER (PARTITION BY ...)`, `LAG()` for MoM growth %, running `SUM()` cumulative revenue, 3-order rolling `AVG()` |
| **ACID & Indexing** | `BEGIN TRANSACTION ... COMMIT / ROLLBACK`, composite indexes verified with `EXPLAIN QUERY PLAN` |

---

## Entity-Relationship (ER) Diagram

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : places
    CATEGORIES ||--o{ PRODUCTS : classifies
    ORDERS ||--|{ ORDER_ITEMS : contains
    PRODUCTS ||--o{ ORDER_ITEMS : included_in
    ORDERS ||--o{ PAYMENTS : settled_by
    PRODUCTS ||--o{ INVENTORY_AUDIT : tracked_in

    CUSTOMERS {
        int customer_id PK
        text full_name
        text email UK
        text city
        text state
        text segment
        text created_at
    }
    CATEGORIES {
        int category_id PK
        text category_name UK
        text description
    }
    PRODUCTS {
        int product_id PK
        int category_id FK
        text sku UK
        text product_name
        real unit_price
        real cost_price
        int stock_qty
        int is_active
    }
    ORDERS {
        int order_id PK
        int customer_id FK
        text order_date
        text order_status
        text shipping_city
        real discount_pct
    }
    ORDER_ITEMS {
        int order_item_id PK
        int order_id FK
        int product_id FK
        int quantity
        real unit_price
    }
    PAYMENTS {
        int payment_id PK
        int order_id FK
        text payment_method
        text payment_status
        real amount_paid
        text paid_at
    }
    INVENTORY_AUDIT {
        int audit_id PK
        int product_id FK
        int change_qty
        text reason
        text changed_at
    }
```

---

## Why This Schema Is in 3NF

1. **1NF (Atomic Columns & Primary Keys):** Every table has a single-valued primary key and atomic attributes (no comma-separated product lists in `orders`).
2. **2NF (No Partial Dependencies):** `order_items` resolves the many-to-many relationship between `orders` and `products`. Attributes depending only on `order_id` (`order_date`, `customer_id`) stay in `orders`, while attributes depending only on `product_id` (`product_name`, `cost_price`) stay in `products`.
3. **3NF (No Transitive Dependencies):** Product category metadata lives in `categories` (`category_id -> category_name, description`) rather than repeating inside `products`. Historical `unit_price` is snapshotted in `order_items` so future catalog price updates never corrupt past revenue reports.

---

## Project Structure

```text
ecommerce-sql-analytics/
├── sql/
│   ├── 01_schema.sql                        # 3NF DDL, constraints, and composite indexes
│   ├── 02_seed_data.sql                     # 6-month multi-city transactional dataset
│   ├── 03_views_and_triggers.sql            # Reporting views & stock/audit triggers
│   ├── 04_business_queries.sql              # 12 analytical queries (Basic -> Advanced)
│   └── 05_transactions_and_optimization.sql # ACID transaction + EXPLAIN QUERY PLAN
├── scripts/
│   └── run_project.py                       # Zero-dependency SQLite runner & test suite
├── INTERVIEW_PREP.md                        # 2-minute pitch & GenC SQL Q&A guide
├── .gitignore
├── LICENSE
└── README.md
```

---

## Quick Start

### Prerequisites
- **Python 3.10+** (uses built-in `sqlite3`, no `pip install` needed)

### Run All Queries & Automated Verification
```bash
git clone https://github.com/<your-username>/ecommerce-sql-analytics.git
cd ecommerce-sql-analytics

# Run all views, 12 analytical queries, and automated trigger/ACID/index checks
python scripts/run_project.py
```

### Persist a Local SQLite Database File (for DB Browser / DBeaver Demo)
```bash
python scripts/run_project.py --db retailpulse.db
```

---

## Sample Analytical Queries Included (`sql/04_business_queries.sql`)

1. **Q01:** Monthly Revenue, Order Count & Gross Profit Margin
2. **Q02:** Top 5 Best-Selling Products by Net Revenue & Units Sold
3. **Q03:** Catalog & Customer Audit — Unsold Products & Dormant Customers (`LEFT JOIN` + `UNION ALL`)
4. **Q04:** Repeat Customers with `>= 2` Valid Orders (`GROUP BY` + `HAVING`)
5. **Q05:** Top-Performing Product(s) per Category (`DENSE_RANK() OVER (PARTITION BY ...)`)
6. **Q06:** Month-over-Month Revenue Growth % (`CTE` + `LAG()`)
7. **Q07:** Cumulative Running Revenue Across Months (`UNBOUNDED PRECEDING AND CURRENT ROW`)
8. **Q08:** Cross-Category Affinity — Bought `Electronics` but Never `Books` (`EXISTS` / `NOT EXISTS`)
9. **Q09:** Customer Value Tiering — `Platinum`, `Gold`, `Silver`, `Dormant` (`CASE` on LTV View)
10. **Q10:** Payment Method Performance & Failure/Refund Rate Analysis
11. **Q11:** Financial Reconciliation — Orders with Pending or Mismatched Settlements
12. **Q12:** 3-Order Sliding Moving Average of Order Value (`ROWS BETWEEN 2 PRECEDING AND CURRENT ROW`)

---

## Verification Output Highlights

Running `python scripts/run_project.py` automatically verifies:
- `trg_prevent_oversell` blocks orders exceeding available `stock_qty` and leaves stock intact after `ROLLBACK`.
- `trg_deduct_stock_after_order_item` and `trg_restore_stock_on_cancel` keep `products.stock_qty` and `inventory_audit` synchronized.
- `EXPLAIN QUERY PLAN` confirms composite index usage (`SEARCH orders USING INDEX idx_orders_customer_date`).
