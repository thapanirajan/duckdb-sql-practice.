-- JOINS PRACTICE
-- Write your answer under each question. Check it against the expected result, then joins_solutions.sql.
-- Tables and the definition of revenue: README.md
-- ======================================================================
-- INNER JOIN: keep only rows that match on both sides
-- ======================================================================
-- 1. Laptop suppliers (products, categories, suppliers)
-- For laptops that are not discontinued, show product name, list price and supplier name. Most
-- expensive first.
-- Expected: 92 rows
select
	*
from
	products
LIMIT
	5;

select distinct
	category_name
from
	categories;

select
	p.product_name,
	p.list_price,
	s.supplier_name,
	p.is_discontinued
from
	suppliers s
	JOIN products p ON s.supplier_id = p.supplier_id
	JOIN categories c ON c.category_id = p.category_id
where
	c.category_name = 'Laptops'
	AND NOT p.is_discontinued
order by
	p.list_price DESC;

-- 2. Last day in store (orders, stores)
-- For orders placed in a physical store on 2025-12-31, show order ID, store name and city.
-- Expected: 144 rows
select
	MAX(signup_date) as max_date,
	MIN(signup_date) as min_date
from
	customers
limit
	5;

select
	COUNT(*) as customer_count
from
	customers
where
	signup_date > Date '2022-01-01';

select
	MIN(shipped_date),
	MAX(shipped_date)
from
	orders;

select
	*
from
	orders
where
	shipped_date > '2024-01-01';

select
	COUNT(*)
from
	orders
where
	shipped_date BETWEEN Date '2023-05-1' AND Date '2024-01-01';

select
	shipped_date,
	EXTRACT(
		YEAR
		from
			shipped_date
	) as order_year,
	EXTRACT(
		MONTH
		from
			shipped_date
	)
from
	orders
where
	shipped_date > Date '2024-01-01';

select
	shipped_date,
	DATE_TRUNC('month', shipped_date) as order_month
from
	orders;

select
	*
from
	orders
where
	shipped_date >= CURRENT_DATE - INTERVAL 30 DAY;

-- ======================================================================
-- LEFT JOIN: keep every row on the left
-- ======================================================================
-- 3. Smartphone reviews (products, categories, reviews)
-- For every smartphone, show product ID, name, number of reviews and average rating (2 decimals).
-- Products with no reviews must show 0, not 1.
-- Expected: 120 rows
-- 4. Recent hires by department: ON or WHERE? (departments, employees)
-- Show every department and how many employees it hired on or after 2025-01-01. Departments with
-- none must still appear, with 0.
-- Expected: 11 rows
-- 5. Expensive ranges (suppliers, products)
-- Show every supplier and how many of its products cost more than 1,500, including suppliers with
-- 0. Highest count first, then name.
-- Expected: 120 rows
-- ======================================================================
-- RIGHT JOIN: keep every row on the right
-- ======================================================================
-- 6. Stores per country (stores, countries)
-- Start with FROM stores. Use a RIGHT JOIN to show every country and its number of stores,
-- including 0.
-- Expected: 15 rows
-- 7. Flip it (stores, countries)
-- Get exactly the same result as the previous question using LEFT JOIN.
-- Expected: 15 rows
-- ======================================================================
-- FULL OUTER JOIN: keep every row from both sides
-- ======================================================================
-- 8. Christmas Eve against Christmas Day (orders, order_items)
-- Compare units sold per product on 2025-12-24 and 2025-12-25, excluding cancelled orders. Include
-- products sold on either day, with 0 for a day without sales. Show product ID and both totals.
-- Expected: 1538 rows
-- 9. November or December? (orders)
-- Put customers who ordered in November or December 2025 into three groups: 'Nov only', 'Dec only'
-- and 'Both'. Count each group. Include all order statuses.
-- Expected: 3 rows
-- ======================================================================
-- CROSS JOIN: every combination
-- ======================================================================
-- 10. Region and channel grid (countries, orders)
-- List every possible combination of region and sales channel.
-- Expected: 18 rows
-- 11. Fill the gaps (departments, employees)
-- Show the number of hires for every department in each of 2023, 2024 and 2025, with 0 where there
-- were none. Build the full grid first, then attach the hires.
-- Expected: 33 rows
-- ======================================================================
-- SELF JOIN: a table joined to itself
-- ======================================================================
-- 12. Who is the boss? (employees)
-- List every employee's ID, name and their manager's name. Keep the person with no manager.
-- Expected: 1200 rows
-- 13. Hired together (employees)
-- Find pairs of employees in the same department with the same hire date. List each pair once, and
-- never pair someone with themselves. Show both IDs, department ID and hire date.
-- Expected: 22 rows
-- 14. Referrals across borders (customers)
-- How many customers were referred by someone who lives in a different country?
-- Expected: cross_border_referrals = 8928
-- ======================================================================
-- MULTIPLE TABLE JOINS
-- ======================================================================
-- 15. One order, full story (orders, customers, countries, order_items, products, categories)
-- For order 2, show one row per item: customer's first name, country, product name, category name
-- and quantity.
-- Expected: 3 rows
-- 16. Shopping abroad (orders, customers, stores)
-- How many in-store orders were placed in a store outside the customer's own country?
-- Expected: orders_abroad = 85020
-- 17. Revenue by supplier country (countries, suppliers, products, order_items, orders)
-- Show 2025 revenue (2 decimals) by the supplier's country, highest first. Revenue is defined in
-- README.md: leave out cancelled orders.
-- Expected: 13 rows
-- ======================================================================
-- JOINING ON MULTIPLE CONDITIONS
-- ======================================================================
-- 18. Most refunded products (returns, order_items, products)
-- Show the 5 products with the highest total refund: product ID, name and total. An order line is
-- identified by order_id AND line_number together.
-- Expected: 5 rows
-- 19. Salary on a past date (employees, salary_history)
-- Show employee ID, last name and the salary in force on 2024-06-30. Include everyone with a salary
-- on that date, even if they have since left. The from and to dates are both inclusive, and the
-- newest salary has an empty effective_to.
-- Expected: 1064 rows
-- ======================================================================
-- SEMI JOIN: "has a match", without duplicating rows
-- ======================================================================
-- 20. Nepali store shoppers (customers, countries, orders)
-- How many customers from Nepal have placed at least one in-store order? Use EXISTS or IN.
-- Expected: customers = 2586
-- 21. Verified reviews (reviews, orders, order_items)
-- How many reviews were written by a customer who has ordered that same product at least once?
-- Count each review once.
-- Expected: verified_reviews = 135906
-- ======================================================================
-- ANTI JOIN: "has no match"
-- ======================================================================
-- 22. Never sold (products, order_items)
-- List the ID and name of products that appear in no order. Write it twice: with NOT EXISTS, and
-- with LEFT JOIN ... IS NULL.
-- Expected: 68 rows
-- 23. Silent buyers (customers, orders, reviews)
-- How many customers who signed up in 2023 have ordered at least once but never written a review?
-- Expected: silent_buyers = 719
-- 24. No completed payment (orders, payments)
-- How many orders have no payment with status 'completed'? Orders with only failed or refunded
-- payments count, and so do orders with no payments at all.
-- Expected: orders_without_completed_payment = 31035
-- ======================================================================
-- UNION and UNION ALL: stack results
-- ======================================================================
-- 25. All our cities (customers, stores)
-- List every different city that has a customer or a store, once each, in alphabetical order.
-- Expected: 50 rows
-- 26. Customer timeline (orders, reviews, returns)
-- Build one timeline for customer 13 with columns event_date and event_type ('order', 'review' or
-- 'return'). Oldest first. Should you use UNION or UNION ALL?
-- Expected: 9 rows
-- ======================================================================
-- INTERSECT: rows in both results
-- ======================================================================
-- 27. Every channel (orders)
-- How many customers ordered through web, mobile AND store during 2025?
-- Expected: customers = 14050
-- ======================================================================
-- EXCEPT: rows in the first result but not the second
-- ======================================================================
-- 28. Cities without a store (customers, stores)
-- Which cities have customers but no store?
-- Expected: 5 rows
-- 29. Viewed, never added (web_events)
-- How many products were viewed on 2025-12-31 but not added to a cart that day? Event types are
-- 'product_view' and 'add_to_cart'.
-- Expected: products = 673
-- ======================================================================
-- DUPLICATES AFTER JOINS
-- ======================================================================
-- 30. Orders per category (order_items, products, categories)
-- For each category that has sales, show the number of order lines and the number of different
-- orders. Most orders first. Why do the two numbers differ?
-- Expected: 16 rows
-- 31. Shipping on laptop orders (orders, order_items, products, categories)
-- What is the total shipping fee of orders that contain at least one laptop? Count each order's fee
-- once, even if it has two laptop lines.
-- Expected: total_shipping = 203339.24
-- 32. Fix the broken report (orders, order_items, payments)
-- For orders placed in December 2025, show total units ordered and total completed payment amount,
-- in one row. Joining all three tables directly gives about 71 million for payments, which is far
-- too high.
-- Expected: total_units = 108160, total_paid = 19636883.97
-- ======================================================================
-- MANY-TO-MANY: orders and products, linked by order_items
-- ======================================================================
-- 33. Laptop and headphones (orders, order_items, products, categories)
-- How many customers have bought something from Laptops and something from Headphones, in the same
-- order or different ones? Include all order statuses.
-- Expected: customers = 21624
-- 34. Bought together (order_items, products)
-- Which other products appear most often in the same orders as product 1? Show the top 5: product
-- ID, name and number of shared orders. Break ties by lowest product ID.
-- Expected: 5 rows
-- ======================================================================
-- JOIN CARDINALITY: how many rows will I get?
-- ======================================================================
-- 35. Is it really unique? (reviews)
-- Before joining reviews to customers and products, check the key. How many (customer_id,
-- product_id) pairs appear more than once in reviews?
-- Expected: repeated_pairs = 367
-- 36. Payments per order (orders, payments)
-- How many orders have 0 payments, 1 payment, 2 payments, and so on? Include failed and refunded
-- payments.
-- Expected: 4 rows
-- 37. Predict the row count (orders, order_items, payments)
-- Orders 1 to 1000 are inner joined to order_items and payments, both on order_id. WITHOUT running
-- that join, calculate how many rows it returns. Then run the join to check yourself.
-- Expected: predicted_rows = 2410
