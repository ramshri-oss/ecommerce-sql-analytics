-- ============================================================================
-- RetailPulse E-Commerce Analytics Database
-- File: sql/04_business_queries.sql
-- Purpose: 12 real-world interview & business intelligence SQL queries
-- ============================================================================

-- [Q01] Monthly Revenue, Order Count & Gross Profit Margin (Joins + Aggregation)
SELECT
    SUBSTR(order_date, 1, 7)                                 AS order_month,
    COUNT(*)                                                 AS total_orders,
    ROUND(SUM(gross_amount), 2)                              AS gross_revenue,
    ROUND(SUM(net_amount), 2)                                AS net_revenue,
    ROUND(SUM(gross_profit), 2)                              AS total_profit,
    ROUND(100.0 * SUM(gross_profit) / SUM(net_amount), 2)    AS profit_margin_pct
FROM vw_order_financials
WHERE order_status != 'CANCELLED'
GROUP BY SUBSTR(order_date, 1, 7)
ORDER BY order_month;

-- [Q02] Top 5 Best-Selling Products by Net Revenue (Multi-table Join + Ranking)
SELECT
    p.sku,
    p.product_name,
    cat.category_name,
    SUM(oi.quantity)                                                        AS units_sold,
    ROUND(SUM(oi.quantity * oi.unit_price * (1.0 - o.discount_pct / 100.0)), 2) AS net_revenue
FROM order_items oi
JOIN orders     o   ON oi.order_id   = o.order_id
JOIN products   p   ON oi.product_id = p.product_id
JOIN categories cat ON p.category_id = cat.category_id
WHERE o.order_status != 'CANCELLED'
GROUP BY p.product_id, p.sku, p.product_name, cat.category_name
ORDER BY net_revenue DESC
LIMIT 5;

-- [Q03] Catalog & Customer Audit: Unsold Products & Customers With Zero Orders (LEFT JOIN)
SELECT
    'UNSOLD_PRODUCT' AS audit_type,
    p.sku            AS reference_code,
    p.product_name   AS entity_name,
    p.stock_qty      AS metric_value
FROM products p
LEFT JOIN order_items oi ON p.product_id = oi.product_id
WHERE oi.order_item_id IS NULL
UNION ALL
SELECT
    'INACTIVE_CUSTOMER' AS audit_type,
    c.email             AS reference_code,
    c.full_name         AS entity_name,
    0                   AS metric_value
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;

-- [Q04] Repeat Customers With >= 2 Valid Orders & Total Spend (GROUP BY + HAVING)
SELECT
    c.customer_id,
    c.full_name,
    c.city,
    c.segment,
    COUNT(vf.order_id)               AS valid_order_count,
    ROUND(SUM(vf.net_amount), 2)     AS total_net_spend,
    ROUND(AVG(vf.net_amount), 2)     AS avg_order_value
FROM customers c
JOIN vw_order_financials vf ON c.customer_id = vf.customer_id
WHERE vf.order_status != 'CANCELLED'
GROUP BY c.customer_id, c.full_name, c.city, c.segment
HAVING COUNT(vf.order_id) >= 2
ORDER BY total_net_spend DESC;

-- [Q05] Top Product(s) in Each Category Using DENSE_RANK() (Window Function)
WITH product_sales AS (
    SELECT
        cat.category_name,
        p.product_name,
        SUM(oi.quantity) AS units_sold,
        ROUND(SUM(oi.quantity * oi.unit_price * (1.0 - o.discount_pct / 100.0)), 2) AS net_revenue
    FROM order_items oi
    JOIN orders     o   ON oi.order_id   = o.order_id
    JOIN products   p   ON oi.product_id = p.product_id
    JOIN categories cat ON p.category_id = cat.category_id
    WHERE o.order_status != 'CANCELLED'
    GROUP BY cat.category_name, p.product_id, p.product_name
),
ranked_products AS (
    SELECT
        *,
        DENSE_RANK() OVER (PARTITION BY category_name ORDER BY net_revenue DESC) AS category_rank
    FROM product_sales
)
SELECT
    category_name,
    product_name,
    units_sold,
    net_revenue,
    category_rank
FROM ranked_products
WHERE category_rank = 1
ORDER BY net_revenue DESC;

-- [Q06] Month-over-Month Revenue Growth % Using CTE & LAG() (Window Function)
WITH monthly_rev AS (
    SELECT
        SUBSTR(order_date, 1, 7)     AS order_month,
        ROUND(SUM(net_amount), 2)    AS net_revenue
    FROM vw_order_financials
    WHERE order_status != 'CANCELLED'
    GROUP BY SUBSTR(order_date, 1, 7)
)
SELECT
    order_month,
    net_revenue,
    LAG(net_revenue) OVER (ORDER BY order_month) AS prev_month_revenue,
    ROUND(
        CASE
            WHEN LAG(net_revenue) OVER (ORDER BY order_month) IS NULL THEN NULL
            ELSE (net_revenue - LAG(net_revenue) OVER (ORDER BY order_month))
                 * 100.0 / LAG(net_revenue) OVER (ORDER BY order_month)
        END, 2
    ) AS mom_growth_pct
FROM monthly_rev
ORDER BY order_month;

-- [Q07] Cumulative (Running Total) Revenue Across Months (Window Frame)
WITH monthly_rev AS (
    SELECT
        SUBSTR(order_date, 1, 7)  AS order_month,
        ROUND(SUM(net_amount), 2) AS net_revenue
    FROM vw_order_financials
    WHERE order_status != 'CANCELLED'
    GROUP BY SUBSTR(order_date, 1, 7)
)
SELECT
    order_month,
    net_revenue,
    ROUND(SUM(net_revenue) OVER (
        ORDER BY order_month
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ), 2) AS cumulative_revenue
FROM monthly_rev
ORDER BY order_month;

-- [Q08] Customers Who Purchased 'Electronics' But Never Purchased 'Books' (EXISTS / NOT EXISTS)
SELECT
    c.customer_id,
    c.full_name,
    c.city,
    c.segment
FROM customers c
WHERE EXISTS (
    SELECT 1
    FROM orders o
    JOIN order_items oi ON o.order_id    = oi.order_id
    JOIN products    p  ON oi.product_id = p.product_id
    JOIN categories  ct ON p.category_id = ct.category_id
    WHERE o.customer_id = c.customer_id
      AND o.order_status != 'CANCELLED'
      AND ct.category_name = 'Electronics'
)
AND NOT EXISTS (
    SELECT 1
    FROM orders o
    JOIN order_items oi ON o.order_id    = oi.order_id
    JOIN products    p  ON oi.product_id = p.product_id
    JOIN categories  ct ON p.category_id = ct.category_id
    WHERE o.customer_id = c.customer_id
      AND o.order_status != 'CANCELLED'
      AND ct.category_name = 'Books'
)
ORDER BY c.customer_id;

-- [Q09] Customer Value Tiering With CASE Expressions (RFM-Style Segmentation)
SELECT
    customer_id,
    full_name,
    segment,
    valid_orders,
    lifetime_spend,
    COALESCE(last_order_date, 'NEVER') AS last_order_date,
    CASE
        WHEN valid_orders = 0        THEN 'Dormant'
        WHEN lifetime_spend >= 12000 THEN 'Platinum'
        WHEN lifetime_spend >= 5000  THEN 'Gold'
        ELSE 'Silver'
    END AS value_tier
FROM vw_customer_ltv
ORDER BY lifetime_spend DESC, customer_id ASC;

-- [Q10] Payment Method Performance & Failure/Refund Analysis
SELECT
    payment_method,
    COUNT(*)                                                      AS total_attempts,
    SUM(CASE WHEN payment_status = 'SUCCESS'  THEN 1 ELSE 0 END)  AS success_count,
    SUM(CASE WHEN payment_status = 'FAILED'   THEN 1 ELSE 0 END)  AS failed_count,
    SUM(CASE WHEN payment_status = 'REFUNDED' THEN 1 ELSE 0 END)  AS refunded_count,
    ROUND(SUM(CASE WHEN payment_status = 'SUCCESS'
                   THEN amount_paid ELSE 0 END), 2)               AS settled_amount,
    ROUND(100.0 * SUM(CASE WHEN payment_status = 'SUCCESS' THEN 1 ELSE 0 END)
          / COUNT(*), 2)                                          AS success_rate_pct
FROM payments
GROUP BY payment_method
ORDER BY settled_amount DESC;

-- [Q11] Financial Reconciliation: Orders Pending Payment or Mismatched Settlement
WITH order_settlement AS (
    SELECT
        vf.order_id,
        vf.customer_name,
        vf.order_status,
        vf.net_amount AS expected_net_amount,
        ROUND(COALESCE(SUM(CASE WHEN p.payment_status = 'SUCCESS'
                                THEN p.amount_paid ELSE 0 END), 0), 2) AS settled_amount
    FROM vw_order_financials vf
    LEFT JOIN payments p ON vf.order_id = p.order_id
    WHERE vf.order_status != 'CANCELLED'
    GROUP BY vf.order_id, vf.customer_name, vf.order_status, vf.net_amount
)
SELECT
    order_id,
    customer_name,
    order_status,
    expected_net_amount,
    settled_amount,
    ROUND(expected_net_amount - settled_amount, 2) AS balance_due
FROM order_settlement
WHERE ABS(expected_net_amount - settled_amount) > 0.05
ORDER BY order_id;

-- [Q12] 3-Order Moving Average of Net Order Value (Sliding Window Frame)
SELECT
    order_id,
    order_date,
    customer_name,
    net_amount,
    ROUND(AVG(net_amount) OVER (
        ORDER BY order_date, order_id
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ), 2) AS rolling_3_order_avg
FROM vw_order_financials
WHERE order_status != 'CANCELLED'
ORDER BY order_date, order_id;
