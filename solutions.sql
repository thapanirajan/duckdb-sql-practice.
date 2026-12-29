-- One possible answer per exercise. Paste the one you need into DuckDB.
-- Helper pattern used often: line revenue = quantity * unit_price * (100 - discount_pct) / 100

------------------------------ BEGINNER
-- 1
SELECT first_name, last_name, city, signup_date FROM customers
ORDER BY signup_date DESC, customer_id DESC LIMIT 10;

-- 2
SELECT product_name, list_price FROM products WHERE list_price > 1500 ORDER BY list_price DESC;

-- 3
SELECT DISTINCT channel FROM orders;

-- 4
SELECT count(*) AS no_phone FROM customers WHERE phone IS NULL;

-- 5
SELECT first_name, last_name, signup_date FROM customers
WHERE last_name LIKE 'Sh%' AND signup_date >= '2024-01-01' AND signup_date < '2025-01-01';

-- 6
SELECT product_id, product_name FROM products WHERE stock_quantity = 0 AND NOT is_discontinued;

-- 7
SELECT status, count(*) AS orders FROM orders GROUP BY status ORDER BY orders DESC;

-- 8
SELECT min(salary) AS lowest, round(avg(salary), 2) AS average, max(salary) AS highest FROM employees;

-- 9
SELECT year(signup_date) AS signup_year, count(*) AS customers FROM customers GROUP BY 1 ORDER BY 1;

-- 10
SELECT city, count(*) AS customers FROM customers GROUP BY city HAVING count(*) > 2000 ORDER BY customers DESC;

-- 11
SELECT CASE WHEN list_price < 50 THEN 'Budget' WHEN list_price < 300 THEN 'Mid' ELSE 'Premium' END AS price_band,
       count(*) AS products
FROM products GROUP BY 1 ORDER BY 2 DESC;

-- 12
SELECT p.product_name, c.category_name, s.supplier_name
FROM products p
JOIN categories c ON c.category_id = p.category_id
JOIN suppliers s ON s.supplier_id = p.supplier_id;

-- 13  (count the customer column, not *, so empty countries show 0)
SELECT co.country_name, count(cu.customer_id) AS customers
FROM countries co LEFT JOIN customers cu ON cu.country_id = co.country_id
GROUP BY co.country_name ORDER BY customers DESC;

-- 14
SELECT d.department_name FROM departments d
LEFT JOIN employees e ON e.department_id = d.department_id
WHERE e.employee_id IS NULL;

-- 15
SELECT p.product_name, count(*) AS reviews, round(avg(r.rating), 2) AS avg_rating
FROM reviews r JOIN products p ON p.product_id = r.product_id
GROUP BY p.product_id, p.product_name HAVING count(*) >= 50
ORDER BY avg(r.rating) DESC, p.product_id LIMIT 10;

------------------------------ INTERMEDIATE
-- 16
SELECT year(o.order_ts) AS yr, round(sum(oi.quantity * oi.unit_price * (100 - oi.discount_pct) / 100), 2) AS revenue
FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status <> 'cancelled' GROUP BY 1 ORDER BY 1;

-- 17
SELECT c.customer_id, c.first_name, c.last_name,
       round(sum(oi.quantity * oi.unit_price * (100 - oi.discount_pct) / 100), 2) AS spent
FROM customers c
JOIN orders o ON o.customer_id = c.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status <> 'cancelled'
GROUP BY c.customer_id, c.first_name, c.last_name ORDER BY spent DESC LIMIT 10;

-- 18
SELECT count(*) AS never_ordered FROM customers c
WHERE NOT EXISTS (SELECT 1 FROM orders o WHERE o.customer_id = c.customer_id);

-- 19
SELECT e.first_name || ' ' || e.last_name AS employee, e.salary,
       m.first_name || ' ' || m.last_name AS manager, m.salary AS manager_salary
FROM employees e JOIN employees m ON m.employee_id = e.manager_id
WHERE e.salary > m.salary;

-- 20
SELECT p.product_name, p.category_id, p.list_price FROM products p
WHERE p.list_price > (SELECT avg(p2.list_price) FROM products p2 WHERE p2.category_id = p.category_id);

-- 21
SELECT c.category_name, round(100.0 * count(r.return_id) / count(*), 2) AS return_rate_pct
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
JOIN products p ON p.product_id = oi.product_id
JOIN categories c ON c.category_id = p.category_id
LEFT JOIN returns r ON r.order_id = oi.order_id AND r.line_number = oi.line_number
WHERE o.status IN ('delivered', 'returned')
GROUP BY c.category_name ORDER BY return_rate_pct DESC;

-- 22
SELECT order_id, count(*) AS payments, sum(amount) AS total_paid
FROM payments WHERE status = 'completed' GROUP BY order_id HAVING count(*) >= 2 ORDER BY order_id;

-- 23
WITH lines AS (
    SELECT date_trunc('month', o.order_ts)::DATE AS mth, o.channel,
           oi.quantity * oi.unit_price * (100 - oi.discount_pct) / 100 AS revenue
    FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.status <> 'cancelled' AND year(o.order_ts) = 2025
)
SELECT mth,
       round(sum(CASE WHEN channel = 'web' THEN revenue END), 2) AS web,
       round(sum(CASE WHEN channel = 'mobile' THEN revenue END), 2) AS mobile,
       round(sum(CASE WHEN channel = 'store' THEN revenue END), 2) AS store
FROM lines GROUP BY mth ORDER BY mth;

-- 24
SELECT co.country_name, round(avg(o.delivered_date - o.order_ts::DATE), 2) AS avg_days
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
JOIN countries co ON co.country_id = c.country_id
WHERE o.channel IN ('web', 'mobile') AND o.delivered_date IS NOT NULL
GROUP BY co.country_name ORDER BY avg_days;

-- 25  (total each order first, then average the orders)
WITH order_totals AS (
    SELECT o.order_id, o.customer_id, sum(oi.quantity * oi.unit_price * (100 - oi.discount_pct) / 100) AS total
    FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.status <> 'cancelled' GROUP BY o.order_id, o.customer_id
)
SELECT coalesce(c.loyalty_tier, 'None') AS tier, round(avg(t.total), 2) AS avg_order_value
FROM order_totals t JOIN customers c ON c.customer_id = t.customer_id
GROUP BY 1 ORDER BY 2 DESC;

-- 26
SELECT count(*) AS lapsed_customers FROM (
    SELECT customer_id FROM orders WHERE year(order_ts) = 2024
    EXCEPT
    SELECT customer_id FROM orders WHERE year(order_ts) = 2025
);

-- 27
WITH product_revenue AS (
    SELECT c.category_name, p.product_id, p.product_name,
           sum(oi.quantity * oi.unit_price * (100 - oi.discount_pct) / 100) AS revenue
    FROM order_items oi
    JOIN orders o ON o.order_id = oi.order_id
    JOIN products p ON p.product_id = oi.product_id
    JOIN categories c ON c.category_id = p.category_id
    WHERE o.status <> 'cancelled' GROUP BY ALL
)
SELECT category_name, product_name, round(revenue, 2) AS revenue,
       rank() OVER (PARTITION BY category_name ORDER BY revenue DESC) AS rnk
FROM product_revenue
QUALIFY rnk <= 3 ORDER BY category_name, rnk;   -- without QUALIFY: filter in an outer query

-- 28
WITH monthly AS (
    SELECT date_trunc('month', o.order_ts)::DATE AS mth, sum(oi.quantity * oi.unit_price * (100 - oi.discount_pct) / 100) AS revenue
    FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.status <> 'cancelled' GROUP BY 1
)
SELECT mth, round(revenue, 2) AS revenue,
       round(100.0 * (revenue - lag(revenue) OVER (ORDER BY mth)) / lag(revenue) OVER (ORDER BY mth), 1) AS change_pct
FROM monthly ORDER BY mth;

-- 29
WITH daily AS (
    SELECT o.order_ts::DATE AS day, sum(oi.quantity * oi.unit_price * (100 - oi.discount_pct) / 100) AS revenue
    FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.status <> 'cancelled' AND o.order_ts >= '2025-12-01' AND o.order_ts < '2026-01-01' GROUP BY 1
)
SELECT day, round(revenue, 2) AS revenue, round(sum(revenue) OVER (ORDER BY day), 2) AS running_total
FROM daily ORDER BY day;

-- 30  (dense_rank, so ties for first place do not hide the second salary)
SELECT * FROM (
    SELECT d.department_name, e.first_name, e.last_name, e.salary,
           dense_rank() OVER (PARTITION BY e.department_id ORDER BY e.salary DESC) AS rnk
    FROM employees e JOIN departments d ON d.department_id = e.department_id
) WHERE rnk = 2 ORDER BY department_name;

------------------------------ ADVANCED
-- 31  (start 6 days early so the first days of 2025 have a full window)
WITH daily AS (
    SELECT order_ts::DATE AS day, count(*) AS orders FROM orders WHERE order_ts >= '2024-12-26' GROUP BY 1
), averaged AS (
    SELECT day, orders, round(avg(orders) OVER (ORDER BY day ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 1) AS avg_7d FROM daily
)
SELECT * FROM averaged WHERE day >= '2025-01-01' ORDER BY day;

-- 32
WITH spend AS (
    SELECT o.customer_id, sum(oi.quantity * oi.unit_price * (100 - oi.discount_pct) / 100) AS spent
    FROM orders o JOIN order_items oi ON oi.order_id = o.order_id WHERE o.status <> 'cancelled' GROUP BY 1
), grouped AS (SELECT *, ntile(10) OVER (ORDER BY spent DESC, customer_id) AS decile FROM spend)
SELECT decile, count(*) AS customers, round(100.0 * sum(spent) / sum(sum(spent)) OVER (), 1) AS revenue_pct
FROM grouped GROUP BY decile ORDER BY decile;

-- 33
WITH firsts AS (
    SELECT customer_id, date_trunc('month', min(order_ts)) AS cohort FROM orders GROUP BY 1
), activity AS (
    SELECT DISTINCT f.customer_id, f.cohort, datediff('month', f.cohort, o.order_ts) AS month_no
    FROM firsts f JOIN orders o ON o.customer_id = f.customer_id WHERE year(f.cohort) = 2024
)
SELECT cohort::DATE AS cohort, count(*) FILTER (WHERE month_no = 0) AS customers,
       round(100.0 * count(*) FILTER (WHERE month_no = 1) / count(*) FILTER (WHERE month_no = 0), 1) AS m1_pct,
       round(100.0 * count(*) FILTER (WHERE month_no = 2) / count(*) FILTER (WHERE month_no = 0), 1) AS m2_pct,
       round(100.0 * count(*) FILTER (WHERE month_no = 3) / count(*) FILTER (WHERE month_no = 0), 1) AS m3_pct
FROM activity GROUP BY cohort ORDER BY cohort;

-- 34  (customer_id breaks ties so the result is repeatable)
WITH base AS (
    SELECT o.customer_id, max(o.order_ts) AS last_order, count(DISTINCT o.order_id) AS frequency,
           sum(oi.quantity * oi.unit_price * (100 - oi.discount_pct) / 100) AS money
    FROM orders o JOIN order_items oi ON oi.order_id = o.order_id WHERE o.status <> 'cancelled' GROUP BY 1
), scored AS (
    SELECT customer_id, ntile(5) OVER (ORDER BY last_order, customer_id) AS r,
           ntile(5) OVER (ORDER BY frequency, customer_id) AS f, ntile(5) OVER (ORDER BY money, customer_id) AS m
    FROM base
)
SELECT count(*) AS best_customers FROM scored WHERE r = 5 AND f = 5 AND m = 5;

-- 35
WITH order_totals AS (
    SELECT o.order_id, o.channel, sum(oi.quantity * oi.unit_price * (100 - oi.discount_pct) / 100) AS total
    FROM orders o JOIN order_items oi ON oi.order_id = o.order_id WHERE o.status <> 'cancelled' GROUP BY 1, 2
)
SELECT channel, round(quantile_cont(total, 0.5), 2) AS median_value, round(quantile_cont(total, 0.9), 2) AS p90_value
FROM order_totals GROUP BY channel ORDER BY channel;

-- 36  (average per customer first, then across customers; lag is NULL on the first order)
WITH gaps AS (
    SELECT customer_id, order_ts::DATE - lag(order_ts::DATE) OVER (PARTITION BY customer_id ORDER BY order_ts, order_id) AS days
    FROM orders
), per_customer AS (SELECT customer_id, avg(days) AS avg_days FROM gaps WHERE days IS NOT NULL GROUP BY 1)
SELECT round(avg(avg_days), 1) AS avg_days_between_orders FROM per_customer;

-- 37
WITH RECURSIVE tree AS (
    SELECT category_id, category_name AS path, 1 AS level FROM categories WHERE parent_category_id IS NULL
    UNION ALL
    SELECT c.category_id, t.path || ' > ' || c.category_name, t.level + 1
    FROM categories c JOIN tree t ON c.parent_category_id = t.category_id
)
SELECT * FROM tree ORDER BY path;

-- 38
WITH RECURSIVE reports AS (
    SELECT employee_id AS vp_id, employee_id FROM employees WHERE job_title LIKE 'VP %'
    UNION ALL
    SELECT r.vp_id, e.employee_id FROM employees e JOIN reports r ON e.manager_id = r.employee_id
)
SELECT v.first_name || ' ' || v.last_name AS vp, v.job_title, count(*) - 1 AS people_below
FROM reports r JOIN employees v ON v.employee_id = r.vp_id
GROUP BY v.employee_id, vp, v.job_title ORDER BY people_below DESC;

-- 39  (the two row numbers move together during a run, so their difference identifies it)
WITH numbered AS (
    SELECT employee_id, work_date, status,
           row_number() OVER (PARTITION BY employee_id ORDER BY work_date)
         - row_number() OVER (PARTITION BY employee_id, status ORDER BY work_date) AS run_id
    FROM employee_attendance
), runs AS (
    SELECT employee_id, min(work_date) AS from_date, max(work_date) AS to_date, count(*) AS sick_days
    FROM numbered WHERE status = 'sick' GROUP BY employee_id, run_id
)
SELECT * FROM runs
QUALIFY row_number() OVER (PARTITION BY employee_id ORDER BY sick_days DESC, from_date) = 1
ORDER BY sick_days DESC, employee_id LIMIT 10;

-- 40
WITH flagged AS (
    SELECT visitor_id, event_id, event_ts,
           CASE WHEN event_ts - lag(event_ts) OVER w <= INTERVAL 30 MINUTE THEN 0 ELSE 1 END AS is_new
    FROM web_events WINDOW w AS (PARTITION BY visitor_id ORDER BY event_ts, event_id)
), sessions AS (
    SELECT visitor_id, sum(is_new) OVER (PARTITION BY visitor_id ORDER BY event_ts, event_id) AS session_no FROM flagged
)
SELECT count(*) AS sessions, round(avg(events), 2) AS avg_events
FROM (SELECT visitor_id, session_no, count(*) AS events FROM sessions GROUP BY 1, 2);

-- 41  (earliest time each step was reached after the step before it)
WITH viewed AS (
    SELECT visitor_id, min(event_ts) AS ts FROM web_events WHERE event_type = 'product_view' GROUP BY 1
), carted AS (
    SELECT e.visitor_id, min(e.event_ts) AS ts FROM web_events e JOIN viewed v ON v.visitor_id = e.visitor_id AND e.event_ts > v.ts
    WHERE e.event_type = 'add_to_cart' GROUP BY 1
), bought AS (
    SELECT e.visitor_id FROM web_events e JOIN carted c ON c.visitor_id = e.visitor_id AND e.event_ts > c.ts
    WHERE e.event_type = 'purchase' GROUP BY 1
)
SELECT (SELECT count(DISTINCT visitor_id) FROM web_events) AS visitors, (SELECT count(*) FROM viewed) AS viewed_product,
       (SELECT count(*) FROM carted) AS added_to_cart, (SELECT count(*) FROM bought) AS purchased;

-- 42  (a.product_id < b.product_id stops self-pairs and duplicates)
SELECT p1.product_name AS product_a, p2.product_name AS product_b, count(*) AS orders_together
FROM order_items a
JOIN order_items b ON b.order_id = a.order_id AND a.product_id < b.product_id
JOIN products p1 ON p1.product_id = a.product_id
JOIN products p2 ON p2.product_id = b.product_id
GROUP BY a.product_id, b.product_id, p1.product_name, p2.product_name
ORDER BY orders_together DESC, a.product_id, b.product_id LIMIT 10;

-- 43  (products launched later have no price yet, so they drop out)
SELECT p.product_id, p.product_name, h.price AS price_on_date, h.valid_from
FROM (SELECT *, DATE '2024-06-30' AS as_of FROM products) p
ASOF JOIN product_price_history h ON h.product_id = p.product_id AND p.as_of >= h.valid_from
ORDER BY p.product_id;

-- 44  (rows without an email are dropped: there is nothing to match them on)
WITH cleaned AS (
    SELECT row_id,
        array_to_string([upper(w[1]) || lower(w[2:]) FOR w IN string_split(regexp_replace(trim(full_name), '\s+', ' ', 'g'), ' ')], ' ') AS full_name,
        replace(lower(trim(email)), ' at ', '@') AS email,
        nullif(replace(phone, ' ', '-'), 'N/A') AS phone,
        coalesce(try_strptime(signup_date, '%Y-%m-%d'), try_strptime(signup_date, '%d/%m/%Y'), try_strptime(signup_date, '%b %d, %Y'))::DATE AS signup_date,
        CASE WHEN lower(country) IN ('usa', 'u.s.', 'united states') THEN 'United States'
             WHEN lower(country) IN ('uk', 'great britain', 'united kingdom') THEN 'United Kingdom'
             ELSE (SELECT any_value(c.country_name) FROM countries c WHERE lower(c.country_name) = lower(country)) END AS country,
        try_cast(replace(replace(total_spent, '$', ''), ',', '') AS DECIMAL(10,2)) AS total_spent
    FROM raw_customer_import
)
SELECT * FROM cleaned WHERE email IS NOT NULL
QUALIFY row_number() OVER (PARTITION BY email ORDER BY row_id) = 1 ORDER BY row_id;

-- 45  (two queries)
SELECT attributes->>'color' AS color, count(*) AS products, round(avg(list_price), 2) AS avg_price
FROM products GROUP BY 1 ORDER BY avg_price DESC;
SELECT tag, count(*) AS products FROM (SELECT unnest(tags) AS tag FROM products) GROUP BY tag ORDER BY products DESC;
