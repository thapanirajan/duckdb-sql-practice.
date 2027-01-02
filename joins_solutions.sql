-- JOINS SOLUTIONS
-- Same numbers as joins_practice.sql. Your query may look different and still be right: compare results.

-- ======================================================================
-- INNER JOIN: keep only rows that match on both sides
-- ======================================================================

-- 1. Laptop suppliers (products, categories, suppliers)
SELECT p.product_name, p.list_price, s.supplier_name
FROM products p
JOIN categories c ON c.category_id = p.category_id
JOIN suppliers s ON s.supplier_id = p.supplier_id
WHERE c.category_name = 'Laptops' AND NOT p.is_discontinued
ORDER BY p.list_price DESC;

-- 2. Last day in store (orders, stores)
SELECT o.order_id, s.store_name, s.city
FROM orders o
JOIN stores s ON s.store_id = o.store_id
WHERE o.order_ts::DATE = '2025-12-31'
ORDER BY o.order_id;

-- ======================================================================
-- LEFT JOIN: keep every row on the left
-- ======================================================================

-- 3. Smartphone reviews (products, categories, reviews)
SELECT p.product_id, p.product_name,
       COUNT(r.review_id) AS review_count,   -- COUNT(*) would give 1 for no reviews
       ROUND(AVG(r.rating), 2) AS avg_rating
FROM products p
JOIN categories c ON c.category_id = p.category_id
LEFT JOIN reviews r ON r.product_id = p.product_id
WHERE c.category_name = 'Smartphones'
GROUP BY p.product_id, p.product_name
ORDER BY review_count, p.product_id;

-- 4. Recent hires by department: ON or WHERE? (departments, employees)
SELECT d.department_name, COUNT(e.employee_id) AS hires
FROM departments d
LEFT JOIN employees e
       ON e.department_id = d.department_id
      AND e.hire_date >= '2025-01-01'   -- in WHERE, this would drop empty departments
GROUP BY d.department_name
ORDER BY hires DESC, d.department_name;

-- 5. Expensive ranges (suppliers, products)
SELECT s.supplier_name, COUNT(p.product_id) AS expensive_products
FROM suppliers s
LEFT JOIN products p ON p.supplier_id = s.supplier_id AND p.list_price > 1500
GROUP BY s.supplier_id, s.supplier_name
ORDER BY expensive_products DESC, s.supplier_name;

-- ======================================================================
-- RIGHT JOIN: keep every row on the right
-- ======================================================================

-- 6. Stores per country (stores, countries)
SELECT c.country_name, COUNT(s.store_id) AS store_count
FROM stores s
RIGHT JOIN countries c ON c.country_id = s.country_id
GROUP BY c.country_name
ORDER BY store_count DESC, c.country_name;

-- 7. Flip it (stores, countries)
SELECT c.country_name, COUNT(s.store_id) AS store_count
FROM countries c
LEFT JOIN stores s ON s.country_id = c.country_id
GROUP BY c.country_name
ORDER BY store_count DESC, c.country_name;

-- ======================================================================
-- FULL OUTER JOIN: keep every row from both sides
-- ======================================================================

-- 8. Christmas Eve against Christmas Day (orders, order_items)
WITH eve AS (
    SELECT oi.product_id, SUM(oi.quantity) AS units
    FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_ts::DATE = '2025-12-24' AND o.status <> 'cancelled'
    GROUP BY oi.product_id
),
xmas AS (
    SELECT oi.product_id, SUM(oi.quantity) AS units
    FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_ts::DATE = '2025-12-25' AND o.status <> 'cancelled'
    GROUP BY oi.product_id
)
SELECT COALESCE(e.product_id, x.product_id) AS product_id,
       COALESCE(e.units, 0) AS eve_units,
       COALESCE(x.units, 0) AS xmas_units
FROM eve e
FULL OUTER JOIN xmas x ON x.product_id = e.product_id
ORDER BY product_id;

-- 9. November or December? (orders)
WITH nov AS (
    SELECT DISTINCT customer_id FROM orders
    WHERE order_ts >= '2025-11-01' AND order_ts < '2025-12-01'
),
dec AS (
    SELECT DISTINCT customer_id FROM orders
    WHERE order_ts >= '2025-12-01' AND order_ts < '2026-01-01'
)
SELECT CASE WHEN d.customer_id IS NULL THEN 'Nov only'
            WHEN n.customer_id IS NULL THEN 'Dec only'
            ELSE 'Both' END AS grp,
       COUNT(*) AS customers
FROM nov n
FULL OUTER JOIN dec d ON d.customer_id = n.customer_id
GROUP BY grp
ORDER BY grp;

-- ======================================================================
-- CROSS JOIN: every combination
-- ======================================================================

-- 10. Region and channel grid (countries, orders)
SELECT r.region, ch.channel
FROM (SELECT DISTINCT region FROM countries) r
CROSS JOIN (SELECT DISTINCT channel FROM orders) ch
ORDER BY r.region, ch.channel;

-- 11. Fill the gaps (departments, employees)
SELECT d.department_name, y.yr, COUNT(e.employee_id) AS hires
FROM departments d
CROSS JOIN (VALUES (2023), (2024), (2025)) AS y(yr)
LEFT JOIN employees e
       ON e.department_id = d.department_id
      AND YEAR(e.hire_date) = y.yr
GROUP BY d.department_name, y.yr
ORDER BY d.department_name, y.yr;

-- ======================================================================
-- SELF JOIN: a table joined to itself
-- ======================================================================

-- 12. Who is the boss? (employees)
SELECT e.employee_id,
       e.first_name || ' ' || e.last_name AS employee,
       m.first_name || ' ' || m.last_name AS manager
FROM employees e
LEFT JOIN employees m ON m.employee_id = e.manager_id
ORDER BY e.employee_id;

-- 13. Hired together (employees)
SELECT a.employee_id AS employee_1, b.employee_id AS employee_2,
       a.department_id, a.hire_date
FROM employees a
JOIN employees b
  ON b.department_id = a.department_id
 AND b.hire_date = a.hire_date
 AND b.employee_id > a.employee_id   -- removes self-pairs and mirrored pairs
ORDER BY a.hire_date, employee_1, employee_2;

-- 14. Referrals across borders (customers)
SELECT COUNT(*) AS cross_border_referrals
FROM customers c
JOIN customers r ON r.customer_id = c.referred_by
WHERE r.country_id <> c.country_id;

-- ======================================================================
-- MULTIPLE TABLE JOINS
-- ======================================================================

-- 15. One order, full story (orders, customers, countries, order_items, products, categories)
SELECT cu.first_name, co.country_name, p.product_name, ca.category_name, oi.quantity
FROM orders o
JOIN customers cu ON cu.customer_id = o.customer_id
JOIN countries co ON co.country_id = cu.country_id
JOIN order_items oi ON oi.order_id = o.order_id
JOIN products p ON p.product_id = oi.product_id
JOIN categories ca ON ca.category_id = p.category_id
WHERE o.order_id = 2
ORDER BY oi.line_number;

-- 16. Shopping abroad (orders, customers, stores)
SELECT COUNT(*) AS orders_abroad
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
JOIN stores s ON s.store_id = o.store_id
WHERE s.country_id <> c.country_id;

-- 17. Revenue by supplier country (countries, suppliers, products, order_items, orders)
SELECT co.country_name,
       ROUND(SUM(oi.quantity * oi.unit_price * (100 - oi.discount_pct) / 100), 2) AS revenue
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
JOIN products p ON p.product_id = oi.product_id
JOIN suppliers s ON s.supplier_id = p.supplier_id
JOIN countries co ON co.country_id = s.country_id
WHERE o.status <> 'cancelled'
  AND o.order_ts >= '2025-01-01' AND o.order_ts < '2026-01-01'
GROUP BY co.country_name
ORDER BY revenue DESC;

-- ======================================================================
-- JOINING ON MULTIPLE CONDITIONS
-- ======================================================================

-- 18. Most refunded products (returns, order_items, products)
SELECT p.product_id, p.product_name, SUM(r.refund_amount) AS total_refund
FROM returns r
JOIN order_items oi
  ON oi.order_id = r.order_id
 AND oi.line_number = r.line_number   -- without this, one return matches every line
JOIN products p ON p.product_id = oi.product_id
GROUP BY p.product_id, p.product_name
ORDER BY total_refund DESC
LIMIT 5;

-- 19. Salary on a past date (employees, salary_history)
SELECT e.employee_id, e.last_name, sh.salary
FROM employees e
JOIN salary_history sh
  ON sh.employee_id = e.employee_id
 AND sh.effective_from <= DATE '2024-06-30'
 AND (sh.effective_to >= DATE '2024-06-30' OR sh.effective_to IS NULL)
ORDER BY e.employee_id;

-- ======================================================================
-- SEMI JOIN: "has a match", without duplicating rows
-- ======================================================================

-- 20. Nepali store shoppers (customers, countries, orders)
SELECT COUNT(*) AS customers
FROM customers c
JOIN countries co ON co.country_id = c.country_id
WHERE co.country_name = 'Nepal'
  AND EXISTS (
      SELECT 1 FROM orders o
      WHERE o.customer_id = c.customer_id AND o.channel = 'store'
  );

-- 21. Verified reviews (reviews, orders, order_items)
SELECT COUNT(*) AS verified_reviews
FROM reviews r
WHERE EXISTS (
    SELECT 1
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.customer_id = r.customer_id
      AND oi.product_id = r.product_id
);

-- ======================================================================
-- ANTI JOIN: "has no match"
-- ======================================================================

-- 22. Never sold (products, order_items)
SELECT p.product_id, p.product_name
FROM products p
WHERE NOT EXISTS (SELECT 1 FROM order_items oi WHERE oi.product_id = p.product_id)
ORDER BY p.product_id;
-- Second way:
SELECT p.product_id, p.product_name
FROM products p
LEFT JOIN order_items oi ON oi.product_id = p.product_id
WHERE oi.product_id IS NULL
ORDER BY p.product_id;

-- 23. Silent buyers (customers, orders, reviews)
SELECT COUNT(*) AS silent_buyers
FROM customers c
WHERE c.signup_date >= '2023-01-01' AND c.signup_date < '2024-01-01'
  AND EXISTS (SELECT 1 FROM orders o WHERE o.customer_id = c.customer_id)
  AND NOT EXISTS (SELECT 1 FROM reviews r WHERE r.customer_id = c.customer_id);

-- 24. No completed payment (orders, payments)
SELECT COUNT(*) AS orders_without_completed_payment
FROM orders o
WHERE NOT EXISTS (
    SELECT 1 FROM payments p
    WHERE p.order_id = o.order_id AND p.status = 'completed'
);

-- ======================================================================
-- UNION and UNION ALL: stack results
-- ======================================================================

-- 25. All our cities (customers, stores)
SELECT city FROM customers
UNION
SELECT city FROM stores
ORDER BY city;

-- 26. Customer timeline (orders, reviews, returns)
-- UNION ALL: two events of the same type on one day are both real.
SELECT order_ts::DATE AS event_date, 'order' AS event_type
FROM orders WHERE customer_id = 13
UNION ALL
SELECT review_date, 'review'
FROM reviews WHERE customer_id = 13
UNION ALL
SELECT r.return_date, 'return'
FROM returns r JOIN orders o ON o.order_id = r.order_id
WHERE o.customer_id = 13
ORDER BY event_date, event_type;

-- ======================================================================
-- INTERSECT: rows in both results
-- ======================================================================

-- 27. Every channel (orders)
SELECT COUNT(*) AS customers
FROM (
    SELECT customer_id FROM orders WHERE channel = 'web' AND YEAR(order_ts) = 2025
    INTERSECT
    SELECT customer_id FROM orders WHERE channel = 'mobile' AND YEAR(order_ts) = 2025
    INTERSECT
    SELECT customer_id FROM orders WHERE channel = 'store' AND YEAR(order_ts) = 2025
) AS all_channels;

-- ======================================================================
-- EXCEPT: rows in the first result but not the second
-- ======================================================================

-- 28. Cities without a store (customers, stores)
SELECT city FROM customers
EXCEPT
SELECT city FROM stores
ORDER BY city;

-- 29. Viewed, never added (web_events)
SELECT COUNT(*) AS products
FROM (
    SELECT product_id FROM web_events
    WHERE event_type = 'product_view' AND event_ts::DATE = '2025-12-31'
    EXCEPT
    SELECT product_id FROM web_events
    WHERE event_type = 'add_to_cart' AND event_ts::DATE = '2025-12-31'
) AS viewed_only;

-- ======================================================================
-- DUPLICATES AFTER JOINS
-- ======================================================================

-- 30. Orders per category (order_items, products, categories)
-- One order can hold several products from the same category.
SELECT c.category_name,
       COUNT(*) AS order_lines,
       COUNT(DISTINCT oi.order_id) AS orders
FROM order_items oi
JOIN products p ON p.product_id = oi.product_id
JOIN categories c ON c.category_id = p.category_id
GROUP BY c.category_name
ORDER BY orders DESC;

-- 31. Shipping on laptop orders (orders, order_items, products, categories)
SELECT SUM(o.shipping_fee) AS total_shipping
FROM orders o
WHERE EXISTS (
    SELECT 1
    FROM order_items oi
    JOIN products p ON p.product_id = oi.product_id
    JOIN categories c ON c.category_id = p.category_id
    WHERE oi.order_id = o.order_id AND c.category_name = 'Laptops'
);

-- 32. Fix the broken report (orders, order_items, payments)
WITH dec_orders AS (
    SELECT order_id FROM orders
    WHERE order_ts >= '2025-12-01' AND order_ts < '2026-01-01'
),
units AS (
    SELECT order_id, SUM(quantity) AS units FROM order_items GROUP BY order_id
),
paid AS (
    SELECT order_id, SUM(amount) AS amount FROM payments
    WHERE status = 'completed' GROUP BY order_id
)
SELECT SUM(u.units) AS total_units, SUM(p.amount) AS total_paid
FROM dec_orders d
LEFT JOIN units u ON u.order_id = d.order_id
LEFT JOIN paid p ON p.order_id = d.order_id;

-- ======================================================================
-- MANY-TO-MANY: orders and products, linked by order_items
-- ======================================================================

-- 33. Laptop and headphones (orders, order_items, products, categories)
SELECT COUNT(*) AS customers
FROM (
    SELECT o.customer_id
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    JOIN products p ON p.product_id = oi.product_id
    JOIN categories c ON c.category_id = p.category_id
    WHERE c.category_name IN ('Laptops', 'Headphones')
    GROUP BY o.customer_id
    HAVING COUNT(DISTINCT c.category_name) = 2
) AS both_categories;

-- 34. Bought together (order_items, products)
SELECT other.product_id, p.product_name,
       COUNT(DISTINCT other.order_id) AS shared_orders
FROM order_items this
JOIN order_items other
  ON other.order_id = this.order_id
 AND other.product_id <> this.product_id
JOIN products p ON p.product_id = other.product_id
WHERE this.product_id = 1
GROUP BY other.product_id, p.product_name
ORDER BY shared_orders DESC, other.product_id
LIMIT 5;

-- ======================================================================
-- JOIN CARDINALITY: how many rows will I get?
-- ======================================================================

-- 35. Is it really unique? (reviews)
SELECT COUNT(*) AS repeated_pairs
FROM (
    SELECT customer_id, product_id
    FROM reviews
    GROUP BY customer_id, product_id
    HAVING COUNT(*) > 1
) AS repeated;

-- 36. Payments per order (orders, payments)
SELECT payment_count, COUNT(*) AS orders
FROM (
    SELECT o.order_id, COUNT(p.payment_id) AS payment_count
    FROM orders o
    LEFT JOIN payments p ON p.order_id = o.order_id
    GROUP BY o.order_id
) AS per_order
GROUP BY payment_count
ORDER BY payment_count;

-- 37. Predict the row count (orders, order_items, payments)
-- Each order produces (its items) x (its payments) rows.
WITH i AS (
    SELECT order_id, COUNT(*) AS n FROM order_items
    WHERE order_id BETWEEN 1 AND 1000 GROUP BY order_id
),
p AS (
    SELECT order_id, COUNT(*) AS n FROM payments
    WHERE order_id BETWEEN 1 AND 1000 GROUP BY order_id
)
SELECT SUM(i.n * p.n) AS predicted_rows
FROM i JOIN p ON p.order_id = i.order_id;
-- Check:
SELECT COUNT(*) AS actual_rows
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
JOIN payments p ON p.order_id = o.order_id
WHERE o.order_id BETWEEN 1 AND 1000;
