-- Builds the SQL practice database. Run from this folder:
--   duckdb practice.duckdb -f build_database.sql
-- WARNING: drops and recreates every practice table (use it to reset your data).
-- Data is synthetic and deterministic: "random" values come from hash(id, salt).

DROP TABLE IF EXISTS raw_customer_import;
DROP TABLE IF EXISTS employee_attendance;
DROP TABLE IF EXISTS web_events;
DROP TABLE IF EXISTS reviews;
DROP TABLE IF EXISTS returns;
DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS product_price_history;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS suppliers;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS salary_history;
DROP TABLE IF EXISTS employees;
DROP TABLE IF EXISTS departments;
DROP TABLE IF EXISTS stores;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS countries;

-- u(): repeatable pseudo-random number in [0, 1).  pick(): random list element.
CREATE OR REPLACE TEMP MACRO u(i, s) AS (hash(i, s) % 1000003)::DOUBLE / 1000003::DOUBLE;
CREATE OR REPLACE TEMP MACRO pick(l, i, s) AS l[1 + floor(u(i, s) * len(l))::INT];

------------------------------------------------------------------ geography
CREATE TABLE countries (
    country_id INTEGER PRIMARY KEY, country_name VARCHAR NOT NULL, region VARCHAR NOT NULL);
CREATE TEMP TABLE geo AS SELECT * FROM (VALUES
    (1,'United States','North America',['New York','Chicago','Houston','Seattle','Denver']),
    (2,'India','Asia',['Mumbai','Delhi','Bengaluru','Chennai','Kolkata']),
    (3,'United Kingdom','Europe',['London','Manchester','Leeds','Bristol']),
    (4,'Nepal','Asia',['Kathmandu','Pokhara','Lalitpur','Biratnagar']),
    (5,'Germany','Europe',['Berlin','Munich','Hamburg','Cologne']),
    (6,'Canada','North America',['Toronto','Vancouver','Montreal','Calgary']),
    (7,'Australia','Oceania',['Sydney','Melbourne','Brisbane','Perth']),
    (8,'France','Europe',['Paris','Lyon','Marseille']),
    (9,'Brazil','South America',['Sao Paulo','Rio de Janeiro','Brasilia']),
    (10,'Japan','Asia',['Tokyo','Osaka','Kyoto']),
    (11,'Spain','Europe',['Madrid','Barcelona','Valencia']),
    (12,'South Africa','Africa',['Cape Town','Johannesburg','Durban']),
    (13,'Mexico','North America',['Mexico City','Guadalajara','Monterrey']),
    (14,'New Zealand','Oceania',['Auckland','Wellington']),
    (15,'Iceland','Europe',['Reykjavik'])  -- deliberately has no customers
) t(country_id, country_name, region, cities);
INSERT INTO countries SELECT country_id, country_name, region FROM geo;

CREATE TEMP TABLE names AS SELECT
    ['James','Mary','Robert','Linda','David','Sarah','Daniel','Emma','Olivia','Liam','Noah','Sophia','Lucas','Mia','Ethan',
     'Aarav','Priya','Rohan','Anjali','Vikram','Sita','Bikash','Sunita','Prakash','Asmita','Suman','Kiran','Nabin','Puja','Rajesh',
     'Hans','Greta','Pierre','Camille','Mateo','Lucia','Carlos','Ana','Yuki','Haruto','Thabo','Zanele','Jack','Chloe','Omar'] AS fn,
    ['Smith','Johnson','Brown','Garcia','Miller','Davis','Wilson','Taylor','Clark','Lewis','Sharma','Patel','Singh','Gupta','Thapa',
     'Shrestha','Gurung','Adhikari','Karki','Rai','Tamang','Mueller','Schmidt','Dubois','Martin','Silva','Santos','Tanaka','Sato','Nkosi',
     'Dlamini','Lopez','Hernandez','Walker','Young','King','Wright','Scott','Hill','Ahmed'] AS ln;

------------------------------------------------------------------ customers (50,000; ids follow signup date)
CREATE TABLE customers (
    customer_id INTEGER PRIMARY KEY, first_name VARCHAR NOT NULL, last_name VARCHAR NOT NULL,
    email VARCHAR UNIQUE NOT NULL, phone VARCHAR, birth_date DATE, gender VARCHAR,
    city VARCHAR NOT NULL, country_id INTEGER NOT NULL REFERENCES countries(country_id),
    signup_date DATE NOT NULL, loyalty_tier VARCHAR,            -- NULL = not in loyalty program
    referred_by INTEGER, marketing_opt_in BOOLEAN NOT NULL);    -- referred_by -> customers.customer_id
INSERT INTO customers
SELECT i, f, l, lower(f || '.' || l || i || '@example.com'),
    CASE WHEN u(i,3) > 0.15 THEN '+' || (1 + hash(i,4) % 98) || '-' || lpad((hash(i,5) % 10000000)::VARCHAR, 7, '0') END,
    CASE WHEN u(i,6) > 0.08 THEN DATE '1950-01-01' + floor(u(i,7) * 20400)::INT END,
    CASE WHEN u(i,8) < 0.47 THEN 'F' WHEN u(i,8) < 0.94 THEN 'M' WHEN u(i,8) < 0.97 THEN 'X' END,
    pick(g.cities, i, 10), g.country_id,
    DATE '2021-01-01' + floor(1826 * pow((i - 0.5) / 50000, 0.8))::INT,
    CASE WHEN u(i,11) < 0.04 THEN 'Platinum' WHEN u(i,11) < 0.14 THEN 'Gold'
         WHEN u(i,11) < 0.32 THEN 'Silver' WHEN u(i,11) < 0.6 THEN 'Bronze' END,
    CASE WHEN i > 100 AND u(i,12) < 0.2 THEN 1 + floor(u(i,13) * (i - 1))::INT END,
    u(i,14) < 0.55
FROM (SELECT i::INT AS i, pick(fn, i, 1) AS f, pick(ln, i, 2) AS l,
             1 + floor(14 * pow(u(i,9), 1.7))::INT AS cid
      FROM range(1, 50001) r(i), names) c
JOIN geo g ON g.country_id = c.cid ORDER BY i;

------------------------------------------------------------------ stores, departments, employees
CREATE TABLE stores (
    store_id INTEGER PRIMARY KEY, store_name VARCHAR NOT NULL, city VARCHAR NOT NULL,
    country_id INTEGER NOT NULL REFERENCES countries(country_id), opened_date DATE NOT NULL);
INSERT INTO stores
SELECT row_number() OVER (ORDER BY country_id, city), city || ' Store', city, country_id,
       DATE '2010-01-01' + floor(u(city, 20) * 4500)::INT
FROM (SELECT country_id, unnest(cities) AS city FROM geo WHERE country_id <= 12);

CREATE TABLE departments (
    department_id INTEGER PRIMARY KEY, department_name VARCHAR NOT NULL, annual_budget DECIMAL(12,2) NOT NULL);
INSERT INTO departments VALUES
    (1,'Sales',32000000),(2,'Engineering',14000000),(3,'Marketing',9000000),(4,'Finance',7000000),
    (5,'Human Resources',5000000),(6,'Customer Support',11000000),(7,'Logistics',10000000),
    (8,'Legal',4000000),(9,'Data & Analytics',8000000),(10,'Procurement',5500000),
    (11,'Innovation Lab',1500000);  -- deliberately has no employees

CREATE TEMP TABLE emp AS
WITH a AS (
    SELECT i::INT AS i,
        CASE WHEN i = 1 THEN 1 WHEN i <= 11 THEN 2 WHEN i <= 91 THEN 3 ELSE 4 END AS lvl,
        CASE WHEN i = 1 THEN NULL WHEN i <= 11 THEN i - 1 WHEN i <= 91 THEN (i - 12) % 10 + 1
             WHEN u(i,30) < 0.35 THEN 1 ELSE 2 + floor(u(i,31) * 9)::INT END::INT AS dept
    FROM range(1, 1201) r(i)
)
SELECT *,
    CASE lvl WHEN 1 THEN NULL WHEN 2 THEN 1 WHEN 3 THEN dept + 1
             ELSE 11 + dept + 10 * floor(u(i,32) * 8)::INT END::INT AS mgr,
    CASE lvl WHEN 1 THEN DATE '2012-01-02'
             WHEN 2 THEN DATE '2012-02-01' + floor(u(i,33) * 900)::INT
             WHEN 3 THEN DATE '2014-06-01' + floor(u(i,33) * 1700)::INT
             ELSE DATE '2016-01-01' + floor(u(i,33) * 3600)::INT END AS hired,
    CASE lvl WHEN 1 THEN 210000 WHEN 2 THEN 110000 + u(i,34) * 35000 WHEN 3 THEN 62000 + u(i,34) * 28000
             ELSE 34000 + u(i,34) * 34000 END * CASE WHEN dept IN (2,8,9) THEN 1.2 ELSE 1 END AS start_sal,
    0.02 + u(i,35) * 0.045 AS raise,
    CASE WHEN lvl = 4 AND u(i,36) < 0.09 THEN DATE '2024-02-01' + floor(u(i,37) * 690)::INT END AS term
FROM a;
UPDATE emp SET term = NULL WHERE term <= hired + 60;

CREATE TEMP TABLE sal AS
SELECT i, (hired + to_years(k::INT))::DATE AS eff,
       round(start_sal * pow(1 + raise, k), -3)::DECIMAL(10,2) AS salary
FROM emp, range(0, 14) r(k)
WHERE (hired + to_years(k::INT))::DATE <= coalesce(term, DATE '2025-12-31');

CREATE TABLE employees (
    employee_id INTEGER PRIMARY KEY, first_name VARCHAR NOT NULL, last_name VARCHAR NOT NULL,
    job_title VARCHAR NOT NULL, department_id INTEGER REFERENCES departments(department_id),
    manager_id INTEGER,                                   -- -> employees.employee_id, NULL for the CEO
    hire_date DATE NOT NULL, termination_date DATE,       -- NULL = still employed
    salary DECIMAL(10,2) NOT NULL);                       -- latest salary
INSERT INTO employees
SELECT e.i, pick(fn, e.i, 38), pick(ln, e.i, 39),
    CASE lvl WHEN 1 THEN 'CEO' WHEN 2 THEN 'VP ' || d.department_name WHEN 3 THEN d.department_name || ' Manager'
         ELSE CASE WHEN u(e.i,34) > 0.7 THEN 'Senior ' ELSE '' END || d.department_name || ' Associate' END,
    e.dept, e.mgr, e.hired, e.term, (SELECT arg_max(s.salary, s.eff) FROM sal s WHERE s.i = e.i)
FROM emp e LEFT JOIN departments d ON d.department_id = e.dept, names ORDER BY e.i;

CREATE TABLE salary_history (
    employee_id INTEGER NOT NULL REFERENCES employees(employee_id), salary DECIMAL(10,2) NOT NULL,
    effective_from DATE NOT NULL, effective_to DATE,      -- NULL = latest row
    PRIMARY KEY (employee_id, effective_from));
INSERT INTO salary_history
SELECT i, salary, eff, (lead(eff) OVER (PARTITION BY i ORDER BY eff) - 1)::DATE FROM sal ORDER BY i, eff;

------------------------------------------------------------------ catalogue
CREATE TABLE categories (category_id INTEGER PRIMARY KEY, category_name VARCHAR NOT NULL, parent_category_id INTEGER);
INSERT INTO categories VALUES
    (1,'Electronics',NULL),(2,'Home & Kitchen',NULL),(3,'Clothing',NULL),(4,'Sports & Outdoors',NULL),
    (5,'Books',NULL),(6,'Beauty',NULL),(7,'Toys & Games',NULL),
    (10,'Computers',1),(11,'Phones',1),(12,'Audio',1),(13,'Cookware',2),(14,'Furniture',2),
    (15,'Men''s Clothing',3),(16,'Women''s Clothing',3),(17,'Fitness',4),(18,'Camping',4),
    (19,'Fiction',5),(20,'Non-Fiction',5),(21,'Skincare',6),(22,'Board Games',7),
    (30,'Laptops',10),(31,'Computer Accessories',10),(32,'Smartphones',11),(33,'Phone Cases',11),
    (34,'Headphones',12),(35,'Speakers',12);
CREATE TEMP TABLE leaf AS SELECT row_number() OVER () AS n, * FROM (VALUES
    (30,900,['Laptop','Ultrabook','Notebook PC']),(31,45,['Keyboard','Mouse','USB Hub','Webcam']),
    (32,600,['Smartphone','5G Phone']),(33,18,['Phone Case','Screen Protector']),
    (34,110,['Headphones','Earbuds']),(35,95,['Bluetooth Speaker','Soundbar']),
    (13,55,['Frying Pan','Saucepan','Knife Set']),(14,260,['Desk','Office Chair','Bookshelf']),
    (15,42,['Shirt','Jacket','Jeans']),(16,48,['Dress','Blouse','Coat']),
    (17,60,['Yoga Mat','Dumbbell Set','Resistance Bands']),(18,130,['Tent','Sleeping Bag','Camp Stove']),
    (19,14,['Mystery Novel','Fantasy Novel']),(20,20,['Biography','Cookbook','History Book']),
    (21,26,['Face Cream','Serum','Sunscreen']),(22,34,['Strategy Game','Puzzle','Card Game'])
) t(category_id, base, nouns);

CREATE TABLE suppliers (
    supplier_id INTEGER PRIMARY KEY, supplier_name VARCHAR NOT NULL,
    country_id INTEGER NOT NULL REFERENCES countries(country_id), rating DECIMAL(2,1));
INSERT INTO suppliers
SELECT i::INT, pick(['Summit','Everest','Pacific','Nordic','Golden','Blue River','Vertex','Pioneer','Atlas','Lotus'], i, 40) || ' ' ||
       pick(['Trading','Supplies','Industries','Wholesale','Imports'], i, 41) || ' ' || i,
       1 + floor(u(i,42) * 13)::INT, CASE WHEN u(i,43) > 0.1 THEN round(2.5 + u(i,44) * 2.5, 1) END
FROM range(1, 121) r(i);

CREATE TABLE products (
    product_id INTEGER PRIMARY KEY, product_name VARCHAR NOT NULL,
    category_id INTEGER NOT NULL REFERENCES categories(category_id),
    supplier_id INTEGER NOT NULL REFERENCES suppliers(supplier_id),
    list_price DECIMAL(10,2) NOT NULL, unit_cost DECIMAL(10,2) NOT NULL,
    stock_quantity INTEGER NOT NULL, launch_date DATE NOT NULL, is_discontinued BOOLEAN NOT NULL,
    tags VARCHAR[], attributes JSON);
CREATE TEMP TABLE prod AS
SELECT i::INT AS i, l.category_id, pick(l.nouns, i, 51) AS noun,
       round(l.base * (0.5 + 1.6 * pow(u(i,52), 1.5)), 0) + 0.99 AS p0,
       CASE WHEN i <= 1700 THEN DATE '2019-01-01' + floor((i - 1) * 1460.0 / 1700)::INT
            ELSE DATE '2023-01-01' + floor((i - 1701) * 1000.0 / 300)::INT END AS launched
FROM range(1, 2001) r(i) JOIN leaf l ON l.n = 1 + floor(u(i,50) * 16)::INT;

-- a price is set at launch and may change every ~6 months from 2023 on
CREATE TABLE product_price_history (
    product_id INTEGER NOT NULL, price DECIMAL(10,2) NOT NULL, valid_from DATE NOT NULL,
    PRIMARY KEY (product_id, valid_from));
CREATE TEMP TABLE pph AS
SELECT i, launched AS valid_from, p0::DECIMAL(10,2) AS price FROM prod
UNION ALL
SELECT i, (DATE '2023-01-01' + (k * 182 + floor(u(i, 60 + k) * 120))::INT)::DATE AS vf,
       (round(p0 * (1 + 0.025 * (k + 1) + (u(i, 70 + k) - 0.5) * 0.16), 0) + 0.99)::DECIMAL(10,2)
FROM prod, range(0, 6) r(k) WHERE u(i, 80 + k) < 0.5 AND vf > launched;

INSERT INTO products
SELECT i, pick(['Classic','Pro','Ultra','Eco','Compact','Premium','Essential','Smart','Deluxe','Urban'], i, 53) || ' ' || noun || ' ' ||
          chr((65 + hash(i,54) % 26)::INT) || (100 + hash(i,55) % 900),
    category_id, 1 + floor(u(i,56) * 115)::INT,
    (SELECT arg_max(price, valid_from) FROM pph WHERE pph.i = prod.i),
    round(p0 * (0.4 + u(i,57) * 0.4), 2),
    CASE WHEN u(i,58) < 0.05 THEN 0 ELSE floor(u(i,59) * 800)::INT END, launched, u(i,48) < 0.07,
    list_distinct([pick(['bestseller','new','sale','gift'], i, 45), pick(['eco-friendly','imported','limited','sale'], i, 46)]),
    json_object('color', pick(['black','white','blue','red','green'], i, 47), 'weight_g', 100 + hash(i,49) % 4900,
        'warranty_months', CASE WHEN category_id >= 30 THEN 12 * (1 + hash(i,44) % 3) END,
        'dimensions', json_object('w', 5 + hash(i,43) % 60, 'h', 2 + hash(i,42) % 40))
FROM prod ORDER BY i;
INSERT INTO product_price_history SELECT i, price, valid_from FROM pph ORDER BY i, valid_from;

------------------------------------------------------------------ orders (2023-2025: growth, holiday peaks, repeat buyers)
CREATE TEMP TABLE cal AS
SELECT d::DATE AS d, (SELECT count(*) FROM customers WHERE signup_date <= d) AS n_cust,
    [0.62,0.6,0.68,0.7,0.75,0.72,0.78,0.7,0.7,0.76,1.0,1.0][month(d)] * CASE WHEN isodow(d) >= 6 THEN 1 ELSE 0.8 END AS w
FROM range(DATE '2023-01-01', DATE '2026-01-01', INTERVAL 1 DAY) r(d);

CREATE TEMP TABLE ord AS
WITH a AS (
    SELECT i, DATE '2023-01-01' + floor(1096 * pow(u(i,100), 0.72))::INT AS d,
           CASE WHEN u(i,101) < 0.5 THEN 'web' WHEN u(i,101) < 0.82 THEN 'mobile' ELSE 'store' END AS channel
    FROM range(1, 860001) r(i)
), b AS (
    SELECT a.*, CASE WHEN u(i,103) < 0.45 THEN n_cust - floor(n_cust * 0.5 * pow(u(i,104), 3))::INT  -- recent signups
                     WHEN u(i,103) < 0.75 THEN 10 * floor(n_cust * u(i,104) / 10)::INT               -- loyal shoppers
                     ELSE 1 + floor(n_cust * u(i,104))::INT END AS cust
    FROM a JOIN cal USING (d) WHERE u(i,102) < w
)
SELECT row_number() OVER (ORDER BY ts, i)::INT AS oid, *,
    CASE WHEN channel = 'store' THEN d ELSE d + (1 + floor(u(i,107) * 4))::INT END AS ship,
    CASE WHEN channel = 'store' THEN d ELSE ship + (1 + floor(pow(u(i,108), 1.6) * 11))::INT END AS deliv,
    u(i,109) AS st
FROM (SELECT *, d + to_seconds((6 * 3600 + floor((u(i,105) + u(i,106)) / 2 * 64799))::INT) AS ts
      FROM b WHERE cust >= 1 AND u(cust, 110) > 0.08);  -- ~8% of customers never order

CREATE TEMP TABLE reps AS
SELECT row_number() OVER (ORDER BY i) AS n, count(*) OVER () AS c, i FROM emp
WHERE dept = 1 AND lvl = 4 AND hired < DATE '2023-01-01' AND term IS NULL;

CREATE TABLE orders (
    order_id INTEGER PRIMARY KEY, customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
    order_ts TIMESTAMP NOT NULL, channel VARCHAR NOT NULL,             -- web / mobile / store
    store_id INTEGER REFERENCES stores(store_id),                      -- only for store orders
    employee_id INTEGER REFERENCES employees(employee_id),             -- sales rep, only for store orders
    status VARCHAR NOT NULL,                                           -- processing/shipped/delivered/returned/cancelled
    shipped_date DATE, delivered_date DATE, shipping_fee DECIMAL(6,2) NOT NULL);
INSERT INTO orders
SELECT oid, cust, ts, channel,
    CASE WHEN channel = 'store' THEN 1 + floor(u(o.i,111) * (SELECT count(*) FROM stores))::INT END,
    r.i, status,
    CASE WHEN status NOT IN ('cancelled','processing') THEN ship END,
    CASE WHEN status IN ('delivered','returned') THEN deliv END,
    CASE WHEN channel = 'store' THEN 0 WHEN u(o.i,113) < 0.4 THEN 0 WHEN u(o.i,113) < 0.8 THEN 4.99 ELSE 9.99 END
FROM (SELECT *, CASE WHEN st < 0.06 THEN 'cancelled' WHEN ship > DATE '2025-12-31' THEN 'processing'
                     WHEN deliv > DATE '2025-12-31' THEN 'shipped'
                     WHEN st < 0.13 AND deliv <= DATE '2025-12-01' THEN 'returned' ELSE 'delivered' END AS status FROM ord) o
LEFT JOIN reps r ON o.channel = 'store' AND r.n = 1 + floor(pow(u(o.i,112), 1.4) * r.c)::INT
ORDER BY oid;

------------------------------------------------------------------ order items (~4% of products never sell)
CREATE TEMP TABLE sellable AS
SELECT i, i <= 1700 AS old, row_number() OVER (PARTITION BY i <= 1700 ORDER BY hash(i,120)) AS rn,
       count(*) OVER (PARTITION BY i <= 1700) AS c, launched
FROM prod WHERE u(i,121) > 0.04;

CREATE TEMP TABLE li AS
WITH l AS (
    SELECT oid, d, k, u(oid, 130 + k) < 0.12 AND k > 1 AS want_new,
           nold, nnew,
           1 + floor(nold * pow(u(oid, 140), 1.6))::INT AS first_rn
    FROM ord, range(1, 7) r(k),
         (SELECT max(c) FILTER (WHERE old) AS nold, max(c) FILTER (WHERE NOT old) AS nnew FROM sellable)
    WHERE k <= 1 + floor(6 * pow(u(oid, 131), 2.2))
), p AS (
    SELECT l.*, CASE WHEN k = 1 THEN first_rn
                     WHEN want_new THEN 1 + floor(nnew * u(oid, 150 + k))::INT
                     WHEN k = 2 AND u(oid,160) < 0.2 AND first_rn < nold THEN first_rn + 1  -- bought together
                     ELSE 1 + floor(nold * pow(u(oid, 140 + k), 1.6))::INT END AS rn
    FROM l
)
SELECT oid, any_value(d) AS d, s.i AS pid, min(k) AS k
FROM p JOIN sellable s ON s.old = NOT p.want_new AND s.rn = p.rn AND s.launched <= p.d
GROUP BY oid, s.i;

CREATE TABLE order_items (
    order_id INTEGER NOT NULL REFERENCES orders(order_id), line_number INTEGER NOT NULL,
    product_id INTEGER NOT NULL REFERENCES products(product_id), quantity INTEGER NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL, discount_pct INTEGER NOT NULL,   -- 0, 5, 10 or 20
    PRIMARY KEY (order_id, line_number));
INSERT INTO order_items
SELECT oid, row_number() OVER (PARTITION BY oid ORDER BY k), pid,
    1 + floor(4 * pow(u(oid, 170 + k), 3))::INT, h.price,
    CASE WHEN u(oid, 180 + k) < 0.7 THEN 0 WHEN u(oid, 180 + k) < 0.82 THEN 5 WHEN u(oid, 180 + k) < 0.94 THEN 10 ELSE 20 END
FROM li ASOF JOIN pph h ON li.pid = h.i AND li.d >= h.valid_from
ORDER BY 1, 2;

------------------------------------------------------------------ payments and returns
CREATE TEMP TABLE tot AS
SELECT o.order_id AS oid, any_value(o.order_ts) AS ts, any_value(o.status) AS status,
       (sum(round(oi.quantity * oi.unit_price * (100 - oi.discount_pct) / 100, 2)) + any_value(o.shipping_fee))::DECIMAL(12,2) AS total
FROM orders o JOIN order_items oi USING (order_id) GROUP BY o.order_id;

CREATE TABLE payments (
    payment_id INTEGER PRIMARY KEY, order_id INTEGER NOT NULL REFERENCES orders(order_id),
    payment_ts TIMESTAMP NOT NULL, method VARCHAR NOT NULL,
    amount DECIMAL(12,2) NOT NULL, status VARCHAR NOT NULL);           -- completed / failed / refunded
INSERT INTO payments
SELECT row_number() OVER (ORDER BY ts, oid, part), oid, ts,
       pick(['credit_card','credit_card','credit_card','debit_card','paypal','bank_transfer','gift_card'], oid, 190 + part), amt, st
FROM (
    SELECT oid, 0 AS part, ts + INTERVAL 1 MINUTE AS ts, total AS amt, 'failed' AS st FROM tot WHERE u(oid,195) < 0.04
    UNION ALL
    SELECT oid, k, ts + to_minutes((2 * k)::INT),
           CASE WHEN n = 1 THEN total WHEN k = 1 THEN round(total * 0.6, 2) ELSE total - round(total * 0.6, 2) END,
           CASE WHEN status = 'cancelled' THEN 'refunded' ELSE 'completed' END
    FROM (SELECT *, CASE WHEN u(oid,196) < 0.05 THEN 2 ELSE 1 END AS n FROM tot), range(1, 3) r(k)
    WHERE k <= n AND NOT (status = 'cancelled' AND u(oid,197) < 0.4)   -- many cancelled orders were never paid
) ORDER BY 1;

CREATE TABLE returns (
    return_id INTEGER PRIMARY KEY, order_id INTEGER NOT NULL, line_number INTEGER NOT NULL,
    return_date DATE NOT NULL, reason VARCHAR, refund_amount DECIMAL(12,2) NOT NULL,
    FOREIGN KEY (order_id, line_number) REFERENCES order_items(order_id, line_number));
INSERT INTO returns
SELECT row_number() OVER (ORDER BY rd, order_id, line_number), order_id, line_number, rd,
    CASE WHEN u(order_id,201) > 0.1 THEN pick(['Defective','Wrong item','Changed mind','Changed mind','Arrived late','Not as described'], order_id, 202) END,
    round(quantity * unit_price * (100 - discount_pct) / 100, 2)
FROM (SELECT oi.*, o.delivered_date + (1 + floor(u(order_id,200) * 29))::INT AS rd
      FROM orders o JOIN order_items oi USING (order_id)
      WHERE o.status = 'returned' AND (line_number = 1 OR u(order_id, 203 + line_number) < 0.5));

------------------------------------------------------------------ reviews
CREATE TABLE reviews (
    review_id INTEGER PRIMARY KEY, product_id INTEGER NOT NULL REFERENCES products(product_id),
    customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
    rating INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5), review_text VARCHAR, review_date DATE NOT NULL);
INSERT INTO reviews
SELECT row_number() OVER (ORDER BY rd, order_id, product_id), product_id, customer_id, rating,
    CASE WHEN u(order_id,211) > 0.35 THEN CASE
        WHEN rating >= 4 THEN pick(['Great quality, highly recommend!','Excellent value for the price','Love it. Fast shipping too','Works perfectly','Exactly as described'], order_id, 212)
        WHEN rating = 3 THEN pick(['It is okay, nothing special','Average quality','Decent but shipping was slow'], order_id, 212)
        ELSE pick(['Broke after two weeks','Poor quality, want a refund','Terrible. Do not buy','Not as described'], order_id, 212) END END, rd
FROM (SELECT oi.order_id, oi.product_id, o.customer_id, o.delivered_date + (1 + floor(u(oi.order_id,213) * 25))::INT AS rd,
             greatest(1, least(5, round(2.9 + 1.8 * u(oi.product_id,214) + (u(oi.order_id,215) + u(oi.order_id,216) - 1) * 2.6)))::INT AS rating
      FROM orders o JOIN order_items oi USING (order_id)
      WHERE o.status = 'delivered' AND u(oi.order_id * 10 + oi.line_number, 210) < 0.13)
WHERE rd <= DATE '2025-12-31';

------------------------------------------------------------------ web events, 2025 (no session_id: derive it yourself)
CREATE TABLE web_events (
    event_id INTEGER PRIMARY KEY, visitor_id VARCHAR NOT NULL, customer_id INTEGER,   -- NULL = not logged in
    event_ts TIMESTAMP NOT NULL, event_type VARCHAR NOT NULL,          -- page_view/product_view/add_to_cart/checkout/purchase
    product_id INTEGER, device VARCHAR NOT NULL, traffic_source VARCHAR NOT NULL);
INSERT INTO web_events
WITH s AS (
    SELECT i, 1 + floor(60000 * pow(u(i,300), 1.5))::INT AS v,
        TIMESTAMP '2025-01-01' + to_seconds(floor(u(i,301) * 364.9 * 86400)::BIGINT) AS t0,
        1 + floor(u(i,302) * 4)::INT AS pv, floor(u(i,303) * 4)::INT AS pr,
        (pr > 0 AND u(i,304) < 0.36)::INT AS c, (c = 1 AND u(i,305) < 0.6)::INT AS ch, (ch = 1 AND u(i,306) < 0.7)::INT AS pu,
        pick(['mobile','mobile','mobile','desktop','desktop','tablet'], i, 307) AS device,
        pick(['organic','organic','paid_search','social','email','direct','direct'], i, 308) AS src
    FROM range(1, 330001) r(i)
), e AS (
    SELECT s.*, k, t0 + to_seconds((k * 75 + floor(u(i, 320 + k) * 70))::INT) AS ts,
        CASE WHEN k <= pv THEN 'page_view' WHEN k <= pv + pr THEN 'product_view' WHEN k = pv + pr + 1 THEN 'add_to_cart'
             WHEN k = pv + pr + 2 THEN 'checkout' ELSE 'purchase' END AS et
    FROM s, range(1, 11) r(k) WHERE k <= pv + pr + c + ch + pu
)
SELECT row_number() OVER (ORDER BY ts, i, k), 'v_' || substr(md5(v::VARCHAR), 1, 12),
    CASE WHEN v <= 35000 AND u(i,309) < 0.7 THEN v END, ts, et,
    CASE WHEN et = 'product_view' THEN 1 + floor(1700 * pow(u(i, 340 + k), 1.3))::INT
         WHEN et = 'add_to_cart' THEN 1 + floor(1700 * pow(u(i, 340 + k - 1), 1.3))::INT END, device, src
FROM e;

------------------------------------------------------------------ attendance, weekdays 2024-2025
CREATE TABLE employee_attendance (
    employee_id INTEGER NOT NULL, work_date DATE NOT NULL, status VARCHAR NOT NULL,   -- present/remote/sick/leave
    PRIMARY KEY (employee_id, work_date));
INSERT INTO employee_attendance
SELECT i, d, CASE WHEN u(i * 10000 + wk, 400) < 0.035 THEN 'leave'
                  WHEN u(i * 10000 + wk, 401) < 0.045 AND isodow(d) >= 1 + floor(u(i * 10000 + wk, 402) * 5) THEN 'sick'
                  WHEN u(i * 10000 + wk, 403 + isodow(d)) < 0.2 THEN 'remote' ELSE 'present' END
FROM emp, (SELECT d::DATE AS d, datediff('week', DATE '2024-01-01', d::DATE) AS wk
           FROM range(DATE '2024-01-01', DATE '2026-01-01', INTERVAL 1 DAY) r(d)) c
WHERE isodow(d) <= 5 AND d >= hired AND d <= coalesce(term, DATE '2025-12-31') ORDER BY i, d;

------------------------------------------------------------------ messy import for cleaning practice (all text, duplicates)
CREATE TABLE raw_customer_import (
    row_id INTEGER, full_name VARCHAR, email VARCHAR, phone VARCHAR, signup_date VARCHAR, country VARCHAR, total_spent VARCHAR);
INSERT INTO raw_customer_import
SELECT row_number() OVER (ORDER BY hash(c.customer_id, k))::INT,
    CASE WHEN u(z,500) < 0.3 THEN upper(n) WHEN u(z,500) < 0.5 THEN '  ' || lower(n) || ' ' WHEN u(z,500) < 0.6 THEN replace(n, ' ', '   ') ELSE n END,
    CASE WHEN u(z,501) < 0.05 THEN NULL WHEN u(z,501) < 0.08 THEN replace(email, '@', ' at ') WHEN u(z,501) < 0.35 THEN upper(email) || ' ' ELSE email END,
    CASE WHEN u(z,502) < 0.3 THEN replace(phone, '-', ' ') WHEN u(z,502) < 0.4 THEN 'N/A' ELSE phone END,
    CASE WHEN u(z,503) < 0.4 THEN strftime(signup_date, '%Y-%m-%d') WHEN u(z,503) < 0.7 THEN strftime(signup_date, '%d/%m/%Y')
         WHEN u(z,503) < 0.95 THEN strftime(signup_date, '%b %d, %Y') ELSE 'unknown' END,
    CASE WHEN country_name = 'United States' THEN pick(['USA','U.S.','united states','United States'], z, 504)
         WHEN country_name = 'United Kingdom' THEN pick(['UK','Great Britain','United Kingdom'], z, 504)
         WHEN u(z,505) < 0.2 THEN lower(country_name) ELSE country_name END,
    CASE WHEN u(z,506) < 0.1 THEN '' WHEN u(z,506) < 0.6 THEN '$' || format('{:,.2f}', u(c.customer_id,507) * 5000) ELSE format('{:.2f}', u(c.customer_id,507) * 5000) END
FROM (SELECT *, first_name || ' ' || last_name AS n, customer_id * 10 + k AS z
      FROM customers, range(1, 4) r(k) WHERE customer_id % 6 = 0 AND k <= 1 + floor(3 * pow(u(customer_id,508), 3))) c
JOIN countries USING (country_id);

CHECKPOINT;
SELECT table_name, estimated_size AS row_count, column_count FROM duckdb_tables() WHERE NOT temporary ORDER BY 2 DESC;
