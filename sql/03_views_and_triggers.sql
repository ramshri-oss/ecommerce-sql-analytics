-- ============================================================================
-- RetailPulse E-Commerce Analytics Database
-- File: sql/03_views_and_triggers.sql
-- Purpose: Reusable reporting views and automated inventory audit triggers
-- ============================================================================

PRAGMA foreign_keys = ON;

DROP VIEW IF EXISTS vw_order_financials;
DROP VIEW IF EXISTS vw_customer_ltv;
DROP VIEW IF EXISTS vw_low_stock_alerts;

DROP TRIGGER IF EXISTS trg_prevent_oversell;
DROP TRIGGER IF EXISTS trg_deduct_stock_after_order_item;
DROP TRIGGER IF EXISTS trg_restore_stock_on_cancel;

-- 1. View: Order-level Revenue, Discount, Cost, and Gross Profit
CREATE VIEW vw_order_financials AS
SELECT
    o.order_id,
    o.customer_id,
    c.full_name                                              AS customer_name,
    c.segment                                                AS customer_segment,
    o.order_date,
    o.order_status,
    o.shipping_city,
    o.discount_pct,
    ROUND(SUM(oi.quantity * oi.unit_price), 2)               AS gross_amount,
    ROUND(SUM(oi.quantity * oi.unit_price)
          * (1.0 - o.discount_pct / 100.0), 2)               AS net_amount,
    ROUND(SUM(oi.quantity * p.cost_price), 2)                AS total_cogs,
    ROUND(SUM(oi.quantity * oi.unit_price)
          * (1.0 - o.discount_pct / 100.0)
          - SUM(oi.quantity * p.cost_price), 2)              AS gross_profit
FROM orders o
JOIN customers   c  ON o.customer_id = c.customer_id
JOIN order_items oi ON o.order_id    = oi.order_id
JOIN products    p  ON oi.product_id = p.product_id
GROUP BY
    o.order_id, o.customer_id, c.full_name, c.segment,
    o.order_date, o.order_status, o.shipping_city, o.discount_pct;

-- 2. View: Customer Lifetime Value (LTV) Summary
CREATE VIEW vw_customer_ltv AS
SELECT
    c.customer_id,
    c.full_name,
    c.city,
    c.segment,
    COUNT(CASE WHEN o.order_status != 'CANCELLED' THEN o.order_id END) AS valid_orders,
    ROUND(COALESCE(SUM(CASE WHEN vf.order_status != 'CANCELLED'
                            THEN vf.net_amount ELSE 0 END), 0), 2)     AS lifetime_spend,
    ROUND(COALESCE(AVG(CASE WHEN vf.order_status != 'CANCELLED'
                            THEN vf.net_amount END), 0), 2)            AS avg_order_value,
    MAX(o.order_date)                                                  AS last_order_date
FROM customers c
LEFT JOIN orders o
       ON c.customer_id = o.customer_id
LEFT JOIN vw_order_financials vf
       ON o.order_id = vf.order_id
GROUP BY c.customer_id, c.full_name, c.city, c.segment;

-- 3. View: Low Stock Replenishment Alerts (stock <= 15)
CREATE VIEW vw_low_stock_alerts AS
SELECT
    p.product_id,
    p.sku,
    p.product_name,
    cat.category_name,
    p.stock_qty,
    p.unit_price
FROM products p
JOIN categories cat ON p.category_id = cat.category_id
WHERE p.is_active = 1
  AND p.stock_qty <= 15
ORDER BY p.stock_qty ASC;

-- ============================================================================
-- Triggers: Automated Stock Validation, Deduction & Audit Logging
-- ============================================================================

-- Guardrail: Abort insert if requested quantity exceeds available stock
CREATE TRIGGER trg_prevent_oversell
BEFORE INSERT ON order_items
FOR EACH ROW
WHEN (SELECT stock_qty FROM products WHERE product_id = NEW.product_id) < NEW.quantity
BEGIN
    SELECT RAISE(ABORT, 'Insufficient stock for requested product');
END;

-- Deduct stock and record audit entry after an order item is inserted
CREATE TRIGGER trg_deduct_stock_after_order_item
AFTER INSERT ON order_items
FOR EACH ROW
BEGIN
    UPDATE products
    SET stock_qty = stock_qty - NEW.quantity
    WHERE product_id = NEW.product_id;

    INSERT INTO inventory_audit (product_id, change_qty, reason)
    VALUES (NEW.product_id, -NEW.quantity, 'ORDER_PLACED: order_id=' || NEW.order_id);
END;

-- Restore stock automatically when a non-cancelled order is cancelled
CREATE TRIGGER trg_restore_stock_on_cancel
AFTER UPDATE OF order_status ON orders
FOR EACH ROW
WHEN NEW.order_status = 'CANCELLED' AND OLD.order_status != 'CANCELLED'
BEGIN
    UPDATE products
    SET stock_qty = stock_qty + (
        SELECT oi.quantity
        FROM order_items oi
        WHERE oi.order_id = NEW.order_id
          AND oi.product_id = products.product_id
    )
    WHERE product_id IN (
        SELECT product_id FROM order_items WHERE order_id = NEW.order_id
    );

    INSERT INTO inventory_audit (product_id, change_qty, reason)
    SELECT oi.product_id, oi.quantity, 'ORDER_CANCELLED: order_id=' || NEW.order_id
    FROM order_items oi
    WHERE oi.order_id = NEW.order_id;
END;
