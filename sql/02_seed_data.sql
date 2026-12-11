-- ============================================================================
-- RetailPulse E-Commerce Analytics Database
-- File: sql/02_seed_data.sql
-- Purpose: Realistic multi-month transactional dataset (Jan 2026 - Jun 2026)
-- ============================================================================

PRAGMA foreign_keys = ON;

-- 1. Categories (5 categories)
INSERT INTO categories (category_id, category_name, description) VALUES
(1, 'Electronics',     'Audio, peripherals, smartwatches, and accessories'),
(2, 'Home & Kitchen',  'Appliances, cookware, and smart home essentials'),
(3, 'Apparel',         'Everyday casual wear and activewear'),
(4, 'Books',           'Technical, business, and fiction books'),
(5, 'Fitness',         'Home workout gear and recovery equipment');

-- 2. Products (12 products, including 1 slow/unsold product for LEFT JOIN analysis)
INSERT INTO products (product_id, category_id, sku, product_name, unit_price, cost_price, stock_qty, is_active) VALUES
(1,  1, 'ELEC-101', 'Wireless Noise-Cancelling Headphones', 4999.00, 3100.00, 35, 1),
(2,  1, 'ELEC-102', 'Mechanical Gaming Keyboard',           3499.00, 2100.00, 22, 1),
(3,  1, 'ELEC-103', 'USB-C Multiport Hub',                  1499.00,  750.00, 60, 1),
(4,  1, 'ELEC-104', 'Smart Fitness Band Pro',               2799.00, 1650.00,  8, 1),
(5,  2, 'HOME-201', 'Stainless Steel Electric Kettle',      1799.00,  980.00, 45, 1),
(6,  2, 'HOME-202', 'Air Fryer 4.5L Digital',               6499.00, 4200.00, 14, 1),
(7,  2, 'HOME-203', 'Ceramic Pour-Over Coffee Maker',       1299.00,  620.00, 28, 1),
(8,  3, 'APPR-301', 'Dry-Fit Running T-Shirt',               899.00,  380.00, 90, 1),
(9,  3, 'APPR-302', 'All-Weather Hooded Jacket',            2499.00, 1300.00, 19, 1),
(10, 4, 'BOOK-401', 'SQL & Data Modeling Handbook',          699.00,  290.00, 50, 1),
(11, 4, 'BOOK-402', 'System Design Interview Guide',         899.00,  390.00, 40, 1),
(12, 5, 'FITN-501', 'Adjustable Kettlebell 16kg',           3299.00, 2000.00, 12, 1);

-- 3. Customers (10 customers across major Indian cities & segments, including 1 inactive)
INSERT INTO customers (customer_id, full_name, email, city, state, segment, created_at) VALUES
(1,  'Aarav Sharma',    'aarav.sharma@example.com',    'Bengaluru', 'Karnataka',   'Prime',     '2025-11-12'),
(2,  'Priya Nair',      'priya.nair@example.com',      'Chennai',   'Tamil Nadu',  'Prime',     '2025-12-03'),
(3,  'Rohan Verma',     'rohan.verma@example.com',     'Hyderabad', 'Telangana',   'Consumer',  '2026-01-05'),
(4,  'Sneha Kulkarni',  'sneha.k@example.com',         'Pune',      'Maharashtra', 'Corporate', '2026-01-14'),
(5,  'Karthik Reddy',   'karthik.r@example.com',       'Hyderabad', 'Telangana',   'Prime',     '2026-01-22'),
(6,  'Ananya Iyer',     'ananya.iyer@example.com',     'Chennai',   'Tamil Nadu',  'Consumer',  '2026-02-08'),
(7,  'Vikram Mehta',    'vikram.m@example.com',        'Mumbai',    'Maharashtra', 'Corporate', '2026-02-19'),
(8,  'Divya Menon',     'divya.menon@example.com',     'Kochi',     'Kerala',      'Consumer',  '2026-03-11'),
(9,  'Siddharth Joshi', 'siddharth.j@example.com',     'Bengaluru', 'Karnataka',   'Prime',     '2026-03-25'),
(10, 'Meera Krishnan',  'meera.k@example.com',         'Coimbatore','Tamil Nadu',  'Consumer',  '2026-04-02');

-- 4. Orders (16 orders across Jan-Jun 2026)
INSERT INTO orders (order_id, customer_id, order_date, order_status, shipping_city, discount_pct) VALUES
(1,  1, '2026-01-10', 'DELIVERED', 'Bengaluru', 10.0),
(2,  2, '2026-01-18', 'DELIVERED', 'Chennai',    0.0),
(3,  3, '2026-01-25', 'DELIVERED', 'Hyderabad',  5.0),
(4,  1, '2026-02-04', 'DELIVERED', 'Bengaluru', 10.0),
(5,  4, '2026-02-14', 'DELIVERED', 'Pune',      15.0),
(6,  5, '2026-02-21', 'CANCELLED', 'Hyderabad',  0.0),
(7,  2, '2026-03-03', 'DELIVERED', 'Chennai',   10.0),
(8,  6, '2026-03-15', 'DELIVERED', 'Chennai',    0.0),
(9,  7, '2026-03-27', 'DELIVERED', 'Mumbai',    12.0),
(10, 1, '2026-04-06', 'DELIVERED', 'Bengaluru',  5.0),
(11, 5, '2026-04-19', 'DELIVERED', 'Hyderabad', 10.0),
(12, 8, '2026-04-28', 'DELIVERED', 'Kochi',      0.0),
(13, 9, '2026-05-09', 'DELIVERED', 'Bengaluru', 10.0),
(14, 2, '2026-05-22', 'SHIPPED',   'Chennai',    5.0),
(15, 4, '2026-06-03', 'DELIVERED', 'Pune',      15.0),
(16, 9, '2026-06-15', 'PENDING',   'Bengaluru',  0.0);

-- 5. Order Items (Product 12 'Adjustable Kettlebell 16kg' intentionally has 0 orders)
INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
(1,  1, 1, 4999.00),
(1,  3, 2, 1499.00),
(2,  6, 1, 6499.00),
(2, 10, 1,  699.00),
(3,  2, 1, 3499.00),
(3,  8, 2,  899.00),
(4,  4, 1, 2799.00),
(4, 11, 1,  899.00),
(5,  1, 2, 4999.00),
(5,  3, 3, 1499.00),
(6,  5, 1, 1799.00),
(7,  7, 2, 1299.00),
(7,  9, 1, 2499.00),
(8,  8, 3,  899.00),
(8, 10, 1,  699.00),
(9,  6, 2, 6499.00),
(9,  2, 2, 3499.00),
(10, 5, 1, 1799.00),
(10,11, 2,  899.00),
(11, 1, 1, 4999.00),
(11, 4, 1, 2799.00),
(12, 7, 1, 1299.00),
(12,10, 2,  699.00),
(13, 2, 1, 3499.00),
(13, 3, 1, 1499.00),
(14, 9, 1, 2499.00),
(15, 6, 1, 6499.00),
(15, 5, 2, 1799.00),
(16, 4, 1, 2799.00);

-- 6. Payments (Net payable = SUM(qty * unit_price) * (1 - discount_pct/100))
INSERT INTO payments (order_id, payment_method, payment_status, amount_paid, paid_at) VALUES
(1,  'UPI',         'SUCCESS',  7197.30, '2026-01-10 10:15:00'),
(2,  'CARD',        'SUCCESS',  7198.00, '2026-01-18 14:22:00'),
(3,  'UPI',         'SUCCESS',  5032.15, '2026-01-25 19:05:00'),
(4,  'UPI',         'SUCCESS',  3328.20, '2026-02-04 11:40:00'),
(5,  'NET_BANKING', 'SUCCESS', 12320.75, '2026-02-14 16:00:00'),
(6,  'CARD',        'REFUNDED', 1799.00, '2026-02-22 09:30:00'),
(7,  'UPI',         'SUCCESS',  4587.30, '2026-03-03 18:10:00'),
(8,  'COD',         'SUCCESS',  3396.00, '2026-03-18 12:45:00'),
(9,  'NET_BANKING', 'SUCCESS', 17596.48, '2026-03-27 15:20:00'),
(10, 'UPI',         'SUCCESS',  3417.15, '2026-04-06 08:55:00'),
(11, 'CARD',        'FAILED',   7018.20, '2026-04-19 20:01:00'),
(11, 'UPI',         'SUCCESS',  7018.20, '2026-04-19 20:04:00'),
(12, 'UPI',         'SUCCESS',  2697.00, '2026-04-28 17:30:00'),
(13, 'CARD',        'SUCCESS',  4498.20, '2026-05-09 13:12:00'),
(14, 'UPI',         'SUCCESS',  2374.05, '2026-05-22 11:05:00'),
(15, 'NET_BANKING', 'SUCCESS',  8582.45, '2026-06-03 10:50:00');
-- Note: Order 16 is PENDING (COD or awaiting payment), so no payment row yet.
