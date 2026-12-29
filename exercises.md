# SQL exercises

See [README.md](README.md) for the tables and the definition of revenue. Answers are in [solutions.sql](solutions.sql), under the same numbers. Your query may look different and still be right: compare results.

## Beginner

**Filtering and sorting**

1. List the name, city and signup date of the 10 most recent customers.
2. Which products cost more than 1,500 (`list_price`)? Most expensive first.
3. List the different sales channels in `orders`.
4. How many customers have no phone number?
5. Find customers whose last name starts with "Sh" and who signed up in 2024.
6. List products that are out of stock but not discontinued.

**Aggregating**

7. How many orders are there for each status?
8. What are the lowest, average and highest salaries in the company?
9. How many customers signed up each year?
10. Which cities have more than 2,000 customers?
11. Label products as Budget (under 50), Mid (50 to under 300) or Premium (300 and up), and count each group.

**First joins**

12. Show each product's name with its category name and supplier name.
13. Count customers per country, including countries with none.
14. Which departments have no employees?
15. List the 10 products with the highest average rating, among those with at least 50 reviews.

## Intermediate

**Joins and subqueries**

16. Total revenue per year.
17. The 10 customers who have spent the most.
18. How many customers have never placed an order?
19. List employees who earn more than their manager, with both salaries.
20. Which products cost more than the average price in their own category?
21. Return rate (% of delivered or returned order lines that were returned) by category.
22. Which orders were paid with two or more completed payments?

**CTEs, dates and conditional aggregation**

23. Revenue per month in 2025, with one column per channel.
24. Average delivery time in days by country, for web and mobile orders.
25. Average order value for each loyalty tier. Show customers without a tier as "None".
26. Customers who ordered in 2024 but not in 2025: how many are there?

**Window functions**

27. The top 3 products by revenue in each category.
28. Monthly revenue with the change (%) from the previous month.
29. Running total of revenue by day for December 2025.
30. The second-highest distinct salary in each department, and who earns it.

## Advanced

**Analytics**

31. 7-day moving average of daily orders in 2025. Be careful with the first days of the year.
32. Split customers who have ordered into 10 equal groups by spend. What share of revenue comes from each group?
33. Monthly retention: for customers grouped by month of *first order* in 2024, what % ordered again 1, 2 and 3 months later?
34. RFM: score each customer 1-5 on recency, frequency and money. How many score 5 on all three?
35. Median and 90th percentile order value per channel.
36. Average number of days between a customer's consecutive orders, across all customers with at least 2 orders.

**Recursive queries**

37. Show the full path of every category, such as `Electronics > Computers > Laptops`.
38. For each VP, count everyone below them at any level.

**Gaps, islands and sessions**

39. Find each employee's longest run of consecutive *working days* off sick. Show the 10 longest. (Weekends do not break a run.)
40. Split `web_events` into sessions: a new session starts after 30 minutes without activity. How many sessions are there, and what is the average number of events?
41. Funnel: of all visitors, how many viewed a product, *then* added to cart, *then* purchased, in that order?

**Harder problems**

42. Which 10 pairs of products are most often bought in the same order?
43. Use an ASOF join to find the list price of every product on 2024-06-30.
44. Clean `raw_customer_import`: tidy names and emails, turn dates and amounts into real types, standardise countries, and keep one row per email (the lowest `row_id`).
45. From `products`, find the average price for each `color` in the JSON `attributes`, and count how many products have each tag.

## Extra: changing data

Run these inside `BEGIN;` ... `ROLLBACK;`: insert a customer, raise prices 10% in one category, create a view of monthly revenue, and delete all 1-star reviews. Then use `EXPLAIN ANALYZE` on question 17 to see where the time goes.
