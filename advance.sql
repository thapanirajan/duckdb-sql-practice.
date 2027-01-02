-- 1. Asian cities (customers, countries)
-- For customers in the Asia region who signed up on or after 2024-01-01, count the customers in each city. Keep only cities with more than 450. Show the highest count first.
-- Expected: 7 rows
SELECT
    count(*) as counter,
    c.city
from
    customers c
    LEFT JOIN countries co ON c.country_id = co.country_id
where
    co.region = 'Asia'
    AND signup_date >= '2024-01-01'
group by
    c.city
having
    counter > 450
order by
    counter DESC;

-- 2. Department salaries (employees, departments)
-- For current employees only (termination_date is empty), show each department's name, number of employees, average salary (2 decimals) and highest salary. Keep departments with an average above 66,000, highest average first.
-- Expected: 8 rows
select
    d.department_name,
    COUNT(e.employee_id) as number_of_employees,
    ROUND(AVG(e.salary), 2) as average_salary,
    ROUND(MAX(e.salary), 2) as highest_salary
from
    departments d
    LEFT JOIN employees e ON d.department_id = e.department_id
where
    e.termination_date IS NULL
group by
    d.department_name
having
    average_salary > 66000
order by
    average_salary DESC;

-- 3. Biggest suppliers (products, suppliers)
-- For products that are not discontinued, show each supplier's name, number of products, average list price (2 decimals) and total stock. Keep suppliers with at least 22 products. Sort by number of products, then average price, both highest first.
-- Expected: 9 rows
select
    s.supplier_name,
    COUNT(p.product_id) as product_count,
    AVG(p.list_price) as average_list_price,
    SUM(p.stock_quantity) as total_stock
from
    products p
    join suppliers s on p.supplier_id = s.supplier_id
where
    NOT p.is_discontinued
group by
    s.supplier_name
having
    product_count >= 22
order by
    product_count DESC,
    average_list_price DESC;

-- 4. Busiest stores (orders, stores)
-- For delivered orders placed in 2025, show each store's name, number of orders and number of different customers. Keep stores with more than 790 orders, busiest first.
-- Expected: 10 rows
-- 5. Top categories, a bit harder (orders, order_items, products, categories)
-- For delivered orders placed in 2025, show each category's name, number of different orders, units sold and revenue. Keep categories with revenue above 5,000,000, highest first.
select
    product_name,
    list_price
from
    products
where
    list_price > (
        select
            AVG(list_price)
        from
            products
    )
order by
    list_price DESC;

select
    customer_id,
    first_name,
    city
from
    customers c
where
    country_id in (
        select
            country_id
        from
            countries
        where
            region = 'Asia'
    );

SELECT
    ROUND(AVG(order_count), 2) AS avg_orders
FROM
    (
        SELECT
            customer_id,
            COUNT(*) AS order_count
        FROM
            orders
        GROUP BY
            customer_id
    ) AS per_customer;