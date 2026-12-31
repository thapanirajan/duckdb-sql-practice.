# Subqueries and CTEs

Every example runs on `practice.duckdb`. See [README.md](README.md) for the tables.

**The idea in one line:** both let one query use the result of another. A **subquery** is nested inside the query; a **CTE** is named first, at the top, with `WITH`.

## Part 1: Subqueries

What matters most is the *shape* the inner query returns, because that decides where you can use it.

| Inner query returns | Called | Use it with |
|---|---|---|
| One value | Scalar | `=`, `>`, `<`, or as a column in `SELECT` |
| One column, many rows | List | `IN`, `ANY`, `ALL` |
| A whole table | Derived table | `FROM`, `JOIN` |
| Only "any rows or not?" matters | Existence test | `EXISTS`, `NOT EXISTS` |

### 1.1 Scalar: compare with one value

Products that cost more than the overall average:

```sql
SELECT product_name, list_price
FROM products
WHERE list_price > (SELECT AVG(list_price) FROM products)
ORDER BY list_price DESC;
```

You need the subquery because `WHERE list_price > AVG(list_price)` is an error: `WHERE` runs before aggregation.

In `SELECT`, a scalar subquery puts the same value beside every row:

```sql
SELECT
    product_name,
    list_price,
    ROUND(list_price - (SELECT AVG(list_price) FROM products), 2) AS diff_from_avg
FROM products
ORDER BY diff_from_avg DESC
LIMIT 5;
```

If a scalar subquery returns no rows, its value is `NULL`. If it returns more than one row, DuckDB raises an error.

### 1.2 `IN`: match against a list

Customers who live in Asia:

```sql
SELECT customer_id, first_name, city
FROM customers
WHERE country_id IN (
    SELECT country_id FROM countries WHERE region = 'Asia'
);
```

### 1.3 Derived table: a subquery in `FROM`

Use it to aggregate something already aggregated. Average number of orders per customer, among customers who have ordered:

```sql
SELECT ROUND(AVG(order_count), 2) AS avg_orders
FROM (
    SELECT customer_id, COUNT(*) AS order_count
    FROM orders
    GROUP BY customer_id
) AS per_customer;
```

`AVG(COUNT(*))` is not allowed, so you count in one step and average in the next.

### 1.4 Correlated: the inner query uses the outer row

Current employees who earn more than the average for *their own* department:

```sql
SELECT e.first_name, e.last_name, e.department_id, e.salary
FROM employees e
WHERE e.termination_date IS NULL
  AND e.salary > (
      SELECT AVG(e2.salary)
      FROM employees e2
      WHERE e2.department_id = e.department_id   -- refers to the outer row
        AND e2.termination_date IS NULL
  );
```

Read it as: "for each employee, work out their department's average, then compare."

**How to spot one:** try running the inner query alone. If it fails because it needs a table from outside, it is correlated.

### 1.5 `EXISTS` and `NOT EXISTS`

These ask only whether at least one matching row exists. What you select inside doesn't matter, so `SELECT 1` is the usual habit.

Customers who have never ordered:

```sql
SELECT c.customer_id, c.first_name
FROM customers c
WHERE NOT EXISTS (
    SELECT 1 FROM orders o WHERE o.customer_id = c.customer_id
);
```

### 1.6 `ANY` and `ALL`

- `> ANY (list)`: greater than at least one value
- `> ALL (list)`: greater than every value
- `= ANY (list)` means the same as `IN (list)`

Products that cost more than every product in category 32 (Smartphones):

```sql
SELECT product_name, list_price
FROM products
WHERE list_price > ALL (SELECT list_price FROM products WHERE category_id = 32);
```

### 1.7 The `NOT IN` trap (important)

Which employees manage nobody? This looks right but returns **0 rows**:

```sql
SELECT employee_id, first_name
FROM employees
WHERE employee_id NOT IN (SELECT manager_id FROM employees);
```

The list contains a `NULL`, because someone at the top has no manager. `5 NOT IN (1, 2, NULL)` means `5<>1 AND 5<>2 AND 5<>NULL`. The last part is unknown, so the row is never kept.

`NOT EXISTS` is not affected:

```sql
SELECT e.employee_id, e.first_name
FROM employees e
WHERE NOT EXISTS (
    SELECT 1 FROM employees r WHERE r.manager_id = e.employee_id
);
```

**Rule:** for "has no match", use `NOT EXISTS`. If you use `NOT IN`, add `WHERE manager_id IS NOT NULL` inside.

## Part 2: CTEs

### 2.1 Basic form

```text
WITH name AS (
    SELECT ...
)
SELECT ... FROM name;
```

Here is 1.3 again. Same result, but it reads top to bottom:

```sql
WITH per_customer AS (
    SELECT customer_id, COUNT(*) AS order_count
    FROM orders
    GROUP BY customer_id
)
SELECT ROUND(AVG(order_count), 2) AS avg_orders
FROM per_customer;
```

A CTE exists only for the single statement it belongs to.

### 2.2 Chaining: one step at a time

Write `WITH` once and separate CTEs with commas. Later ones can use earlier ones. Months in 2025 with above-average revenue:

```sql
WITH monthly AS (
    SELECT
        date_trunc('month', o.order_ts) AS month,
        SUM(oi.quantity * oi.unit_price * (100 - oi.discount_pct) / 100) AS revenue
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.status <> 'cancelled'
      AND o.order_ts >= '2025-01-01' AND o.order_ts < '2026-01-01'
    GROUP BY 1
),
average AS (
    SELECT AVG(revenue) AS avg_revenue FROM monthly
)
SELECT m.month, ROUND(m.revenue, 2) AS revenue
FROM monthly m
CROSS JOIN average a
WHERE m.revenue > a.avg_revenue
ORDER BY m.month;
```

Notice that `monthly` is used twice. With subqueries you would have to write it out twice.

**Debugging tip:** to check a step, temporarily replace the final `SELECT` with `SELECT * FROM monthly`.

### 2.3 Aggregate before joining

An order can have many items *and* many payments. Joining both directly multiplies the rows and inflates the totals. Summarise each one first:

```sql
WITH items AS (
    SELECT order_id, COUNT(*) AS item_lines
    FROM order_items
    GROUP BY order_id
),
paid AS (
    SELECT order_id, SUM(amount) AS amount_paid
    FROM payments
    WHERE status = 'completed'
    GROUP BY order_id
)
SELECT o.order_id, i.item_lines, p.amount_paid
FROM orders o
LEFT JOIN items i ON i.order_id = o.order_id
LEFT JOIN paid p ON p.order_id = o.order_id
ORDER BY o.order_id
LIMIT 10;
```

### 2.4 Filtering a window function

`WHERE` cannot use a window function, so calculate it in a CTE and filter afterwards. The most expensive product in each category:

```sql
WITH ranked AS (
    SELECT
        category_id,
        product_name,
        list_price,
        ROW_NUMBER() OVER (
            PARTITION BY category_id ORDER BY list_price DESC, product_id
        ) AS rn
    FROM products
)
SELECT category_id, product_name, list_price
FROM ranked
WHERE rn = 1
ORDER BY category_id;
```

`ROW_NUMBER` keeps one row per category even if prices tie. Use `RANK` to keep ties.

### 2.5 Recursive CTEs

Use these for hierarchies (managers, category trees) and for generating sequences. There are always three parts:

```sql
WITH RECURSIVE counter AS (
    SELECT 1 AS n            -- 1. anchor: where to start
    UNION ALL
    SELECT n + 1             -- 2. recursive part: uses the previous step's rows
    FROM counter
    WHERE n < 5              -- 3. stop condition
)
SELECT n FROM counter;
```

It repeats until a step produces no new rows. Each step sees only the rows from the step before:

| Step | Input | Output |
|---|---|---|
| Anchor | | 1 |
| 1 | 1 | 2 |
| 2 | 2 | 3 |
| 3 | 3 | 4 |
| 4 | 4 | 5 |
| 5 | 5 | nothing, so stop |

On a real tree, everything under Electronics (category 1):

```sql
WITH RECURSIVE tree AS (
    SELECT category_id, category_name, 1 AS level
    FROM categories
    WHERE category_id = 1

    UNION ALL

    SELECT c.category_id, c.category_name, t.level + 1
    FROM categories c
    JOIN tree t ON c.parent_category_id = t.category_id
)
SELECT * FROM tree
ORDER BY level, category_id;
```

There is no `WHERE` stop condition here: it ends when the lowest categories have no children. If the data contained a loop (A under B, B under A), it would never end, so add a limit such as `WHERE t.level < 10` if you don't trust the data.

## Part 3: Which one should I use?

| Situation | Good choice |
|---|---|
| Compare with one value | Scalar subquery |
| Has a match / has no match | `EXISTS` / `NOT EXISTS` |
| You need columns from the other table | `JOIN` |
| Several steps, or a step used twice | CTE |
| Filter on a window function | CTE (or DuckDB's `QUALIFY`) |
| Hierarchy of unknown depth | Recursive CTE |
| Reuse across many queries | View or temp table |

**Speed:** choose for readability first. Modern databases often run a CTE and the equivalent subquery the same way, but this varies by database and version. Check with `EXPLAIN ANALYZE` when a query is slow.

## Part 4: Common mistakes

1. `NOT IN` with a list that contains `NULL` (see 1.7).
2. Using `=` when the subquery returns several rows. Use `IN`.
3. Forgetting the correlation in `EXISTS`. Without `o.customer_id = c.customer_id`, it is true for every row or for none.
4. Unqualified names in a correlated subquery. `WHERE department_id = department_id` compares the column with itself. Always use aliases.
5. Writing `WITH` again before the second CTE, or leaving a comma after the last one.
6. Expecting a CTE to still exist in the next statement.
7. Using `JOIN` just to test for a match, which duplicates rows when there are several matches. Use `EXISTS`.

## Part 5: Practice

Try each one before opening the answer.

**P1.** Which current employees earn the highest salary in the company? *(scalar)*

<details><summary>Answer (1 row: 341,000)</summary>

```sql
SELECT first_name, last_name, salary
FROM employees
WHERE termination_date IS NULL
  AND salary = (SELECT MAX(salary) FROM employees WHERE termination_date IS NULL);
```

</details>

**P2.** List products that have never been reviewed. *(NOT EXISTS)*

<details><summary>Answer (68 rows)</summary>

```sql
SELECT p.product_id, p.product_name
FROM products p
WHERE NOT EXISTS (SELECT 1 FROM reviews r WHERE r.product_id = p.product_id);
```

</details>

**P3.** Which suppliers have at least one product priced over 1,500? List each supplier once. *(EXISTS)*

<details><summary>Answer (33 rows)</summary>

```sql
SELECT s.supplier_name
FROM suppliers s
WHERE EXISTS (
    SELECT 1 FROM products p
    WHERE p.supplier_id = s.supplier_id AND p.list_price > 1500
);
```

</details>

**P4.** Show each customer's most recent order: customer ID, order ID and time. *(correlated, or CTE with a window function)*

<details><summary>Answer (45,764 rows)</summary>

```sql
WITH ranked AS (
    SELECT
        customer_id, order_id, order_ts,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id ORDER BY order_ts DESC, order_id DESC
        ) AS rn
    FROM orders
)
SELECT customer_id, order_id, order_ts
FROM ranked
WHERE rn = 1;
```

</details>

**P5.** Which countries have more customers than the average country? Count only countries that have customers. *(chained CTEs)*

<details><summary>Answer (4 rows, United States first)</summary>

```sql
WITH per_country AS (
    SELECT country_id, COUNT(*) AS customer_count
    FROM customers
    GROUP BY country_id
)
SELECT co.country_name, pc.customer_count
FROM per_country pc
JOIN countries co ON co.country_id = pc.country_id
WHERE pc.customer_count > (SELECT AVG(customer_count) FROM per_country)
ORDER BY pc.customer_count DESC;
```

</details>

**P6.** Starting from employees with no manager as level 1, how many employees are at each level? *(recursive)*

<details><summary>Answer (4 levels: 1, 10, 80, 1,109)</summary>

```sql
WITH RECURSIVE org AS (
    SELECT employee_id, 1 AS level
    FROM employees
    WHERE manager_id IS NULL

    UNION ALL

    SELECT e.employee_id, o.level + 1
    FROM employees e
    JOIN org o ON e.manager_id = o.employee_id
)
SELECT level, COUNT(*) AS employees
FROM org
GROUP BY level
ORDER BY level;
```

</details>

**Next, in [exercises.md](exercises.md):**

- Subqueries: 18, 20
- CTEs: 26, 27, 28, 30
- Recursive CTEs: 37, 38
- Long CTE chains: 33, 34, 40

## Quick self-check

1. What makes a subquery correlated?
2. Why can `NOT IN` return nothing?
3. What are the three parts of a recursive CTE?
4. Why can't you write `WHERE ROW_NUMBER() OVER (...) = 1`?
5. When is a CTE better than a subquery?

<details><summary>Answers</summary>

1. It uses a column from the outer query, so it can't run alone.
2. A `NULL` in the list makes the condition unknown for every row that doesn't match, so no row passes.
3. Anchor, recursive part, stop condition.
4. `WHERE` runs before window functions are calculated.
5. When there are several steps, a step is reused, or you need recursion.

</details>
