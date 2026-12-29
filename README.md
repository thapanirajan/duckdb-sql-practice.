# SQL practice database (DuckDB)

An online/in-store retailer, 2023-2025. All data is made up. Treat "today" as **2025-12-31**.

## Start

```powershell
duckdb practice.duckdb
```

Then try `SHOW TABLES;`, `DESCRIBE orders;`, `SUMMARIZE products;` or `FROM orders LIMIT 5;`. Exit with `.exit`.

For a browser editor instead: `duckdb practice.duckdb -ui`

Only one program can have the file open for writing at a time. Close other connections if you see a lock error.

## Files

- `exercises.md`: 45 questions, beginner to advanced
- `solutions.sql`: one answer for each (try first!)
- `build_database.sql`: rebuilds everything

Changed the data and want it back? This **drops and recreates all the practice tables**:

```powershell
duckdb practice.duckdb -f build_database.sql
```

To experiment safely, use `BEGIN;` ... `ROLLBACK;`.

## Tables

| Table | Rows | What it holds | Joins to |
|---|---:|---|---|
| `countries` | 15 | country, region | |
| `customers` | 50,000 | people, signup date, loyalty tier | `countries`; `referred_by` -> `customers` |
| `stores` | 45 | physical stores | `countries` |
| `departments` | 11 | name, annual budget | |
| `employees` | 1,200 | title, hire date, current salary | `departments`; `manager_id` -> `employees` |
| `salary_history` | 7,119 | salary with from/to dates | `employees` |
| `employee_attendance` | 564,415 | daily status, weekdays 2024-2025 | `employees` |
| `categories` | 26 | category tree, up to 3 levels | `parent_category_id` -> `categories` |
| `suppliers` | 120 | supplier, rating | `countries` |
| `products` | 2,000 | price, cost, stock, tags (list), attributes (JSON) | `categories`, `suppliers` |
| `product_price_history` | 7,521 | price and the date it started | `products` |
| `orders` | 515,819 | one row per order | `customers`, `stores`, `employees` |
| `order_items` | 1,241,055 | one row per product in an order | `orders`, `products` |
| `payments` | 549,147 | payment attempts; orders can have several | `orders` |
| `returns` | 58,200 | returned order lines | `order_items` (`order_id`, `line_number`) |
| `reviews` | 135,906 | rating 1-5, optional text | `products`, `customers` |
| `web_events` | 1,501,362 | site clicks in 2025 | `customers`, `products` |
| `raw_customer_import` | 11,922 | messy text with duplicates, for cleaning | |

## Good to know

- **Line revenue** = `quantity * unit_price * (100 - discount_pct) / 100`. In the exercises, "revenue" excludes shipping and **cancelled** orders, but does not subtract returns.
- Many columns contain NULLs on purpose (`phone`, `birth_date`, `loyalty_tier`, `store_id`, ...).
- Some rows match nothing on purpose: customers with no orders, products never sold, a country with no customers, a department with no employees.
- `web_events` has no session id (you work it out), and its `purchase` events are not linked to `orders`.
