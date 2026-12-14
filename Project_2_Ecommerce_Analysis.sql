-- ============================================================
-- PROJECT 2: E-COMMERCE CUSTOMER RETENTION & VALUE ANALYSIS
-- Database: ecommerce_ analysis
-- Platform: PostgreSQL
-- Dataset: Synthetic / simulated data
--
-- Tables:
--   customers, orders, order_details, products, returns
--
-- Note:
--   discount_pct is stored as a fraction (0.05 = 5%).
--   Therefore revenue uses (1 - discount_pct), not / 100.
-- ============================================================


-- 1. TOTAL DELIVERED REVENUE
SELECT
    ROUND(
        SUM(od.quantity * od.unit_price * (1 - od.discount_pct)),
        2
    ) AS total_delivered_revenue
FROM order_details AS od
JOIN orders AS o
    ON od.order_id = o.order_id
WHERE o.order_status = 'Delivered';


-- 2. ORDER STATUS ANALYSIS
SELECT
    order_status,
    COUNT(*) AS total_orders
FROM orders
GROUP BY order_status
ORDER BY total_orders DESC;


-- 3. ONE-TIME VS REPEAT CUSTOMERS
-- Counts customers who have at least one delivered order.
WITH customer_orders AS (
    SELECT
        customer_id,
        COUNT(*) AS delivered_orders
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
)
SELECT
    CASE
        WHEN delivered_orders = 1 THEN 'One-time Customer'
        WHEN delivered_orders >= 2 THEN 'Repeat Customer'
    END AS customer_type,
    COUNT(*) AS total_customers
FROM customer_orders
GROUP BY customer_type
ORDER BY total_customers DESC;


-- 4. REPEAT PURCHASE RATE
-- Denominator includes customers with at least one delivered order.
WITH customer_orders AS (
    SELECT
        customer_id,
        COUNT(*) AS delivered_orders
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
)
SELECT
    COUNT(*) AS purchasing_customers,
    COUNT(*) FILTER (WHERE delivered_orders >= 2) AS repeat_customers,
    ROUND(
        COUNT(*) FILTER (WHERE delivered_orders >= 2) * 100.0
        / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_purchase_rate
FROM customer_orders;


-- 5. CUSTOMER LIFETIME VALUE (TOP 10 CUSTOMERS)
SELECT
    c.customer_id,
    c.customer_name,
    COUNT(DISTINCT o.order_id) AS delivered_orders,
    ROUND(
        SUM(od.quantity * od.unit_price * (1 - od.discount_pct)),
        2
    ) AS customer_lifetime_value
FROM customers AS c
JOIN orders AS o
    ON c.customer_id = o.customer_id
JOIN order_details AS od
    ON o.order_id = od.order_id
WHERE o.order_status = 'Delivered'
GROUP BY c.customer_id, c.customer_name
ORDER BY customer_lifetime_value DESC
LIMIT 10;


-- 6. PRODUCT PERFORMANCE
SELECT
    p.product_id,
    p.product_name,
    p.category,
    SUM(od.quantity) AS total_quantity_sold,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(
        SUM(od.quantity * od.unit_price * (1 - od.discount_pct)),
        2
    ) AS total_revenue
FROM products AS p
JOIN order_details AS od
    ON p.product_id = od.product_id
JOIN orders AS o
    ON od.order_id = o.order_id
WHERE o.order_status = 'Delivered'
GROUP BY p.product_id, p.product_name, p.category
ORDER BY total_revenue DESC;


-- 7. RETURNS ANALYSIS
SELECT
    return_reason,
    COUNT(*) AS total_returns,
    ROUND(
        COUNT(*) * 100.0 / NULLIF((SELECT COUNT(*) FROM returns), 0),
        2
    ) AS return_percentage
FROM returns
GROUP BY return_reason
ORDER BY total_returns DESC;


-- 8. MONTHLY DELIVERED REVENUE
SELECT
    DATE_TRUNC('month', o.order_date)::date AS sales_month,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(
        SUM(od.quantity * od.unit_price * (1 - od.discount_pct)),
        2
    ) AS monthly_revenue
FROM orders AS o
JOIN order_details AS od
    ON o.order_id = od.order_id
WHERE o.order_status = 'Delivered'
GROUP BY DATE_TRUNC('month', o.order_date)
ORDER BY sales_month;


-- 9. DATA VALIDATION: RECORD COUNTS FOR ALL TABLES
SELECT 'Customers' AS table_name, COUNT(*) AS total_records FROM customers
UNION ALL
SELECT 'Orders', COUNT(*) FROM orders
UNION ALL
SELECT 'Order Details', COUNT(*) FROM order_details
UNION ALL
SELECT 'Products', COUNT(*) FROM products
UNION ALL
SELECT 'Returns', COUNT(*) FROM returns;
