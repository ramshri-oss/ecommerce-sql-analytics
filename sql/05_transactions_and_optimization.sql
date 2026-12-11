-- ============================================================================
-- RetailPulse E-Commerce Analytics Database
-- File: sql/05_transactions_and_optimization.sql
-- Purpose: ACID transaction demo (atomic order placement) & Query Plan check
-- ============================================================================

PRAGMA foreign_keys = ON;

-- 1. Atomic Order Placement Transaction (COMMIT)
BEGIN TRANSACTION;

INSERT INTO orders (order_id, customer_id, order_date, order_status, shipping_city, discount_pct)
VALUES (100, 10, '2026-06-20', 'DELIVERED', 'Coimbatore', 5.0);

-- Triggers trg_prevent_oversell + trg_deduct_stock_after_order_item fire automatically
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (100, 12, 2, 3299.00);

INSERT INTO payments (order_id, payment_method, payment_status, amount_paid, paid_at)
VALUES (100, 'UPI', 'SUCCESS', 6268.10, '2026-06-20 15:10:00');

COMMIT;

-- 2. Query Optimization Check: Verify Index Utilization
EXPLAIN QUERY PLAN
SELECT order_id, order_date, order_status
FROM orders
WHERE customer_id = 1
  AND order_date >= '2026-01-01'
ORDER BY order_date;
