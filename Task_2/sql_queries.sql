/* =====================================================================
   TASK 2 : SQL FOR DATA EXTRACTION
   Dataset : Sample Superstore (table name: orders)
   Engine  : SQLite (also valid, with tiny tweaks, in PostgreSQL)
   =====================================================================
   Table schema (created by db_utils.load_csv_to_db from
   superstore_cleaned.csv):

   orders (
       row_id INTEGER, order_id TEXT, order_date DATE, ship_date DATE,
       ship_mode TEXT, customer_id TEXT, customer_name TEXT, segment TEXT,
       country TEXT, city TEXT, state TEXT, postal_code INTEGER,
       region TEXT, product_id TEXT, category TEXT, sub_category TEXT,
       product_name TEXT, sales REAL, quantity INTEGER, discount REAL,
       profit REAL, order_year INTEGER, order_month INTEGER,
       shipping_days INTEGER, profit_margin REAL
   )
   ===================================================================== */


/* =====================================================================
   SECTION 1 — SQL FUNDAMENTALS (Day 7-8)
   SELECT, WHERE, ORDER BY, LIMIT, GROUP BY, HAVING, JOINS
   ===================================================================== */

-- 1.1 Basic SELECT: peek at the data
SELECT * FROM orders LIMIT 10;

-- 1.2 SELECT specific columns
SELECT order_id, customer_name, category, sales, profit
FROM orders;

-- 1.3 WHERE: filter rows (single condition)
SELECT order_id, customer_name, sales
FROM orders
WHERE category = 'Technology';

-- 1.4 WHERE: multiple conditions
SELECT order_id, sales, discount, profit
FROM orders
WHERE region = 'West' AND discount > 0.2;

-- 1.5 ORDER BY + LIMIT: Top 10 highest-value orders
SELECT order_id, customer_name, sales
FROM orders
ORDER BY sales DESC
LIMIT 10;

-- 1.6 GROUP BY: total sales per category
SELECT category, ROUND(SUM(sales), 2) AS total_sales
FROM orders
GROUP BY category
ORDER BY total_sales DESC;

-- 1.7 GROUP BY with multiple columns: sales per category + region
SELECT category, region, ROUND(SUM(sales), 2) AS total_sales
FROM orders
GROUP BY category, region
ORDER BY category, total_sales DESC;

-- 1.8 HAVING: sub-categories where total profit is negative (loss-making)
SELECT sub_category, ROUND(SUM(profit), 2) AS total_profit
FROM orders
GROUP BY sub_category
HAVING SUM(profit) < 0
ORDER BY total_profit ASC;

-- 1.9 JOIN example: this dataset is a single flat table, so we simulate a
-- realistic join by building a small lookup table of regional managers
-- and joining it back onto orders (demonstrates INNER JOIN / LEFT JOIN).
DROP TABLE IF EXISTS region_managers;
CREATE TABLE region_managers (
    region TEXT PRIMARY KEY,
    manager_name TEXT
);
INSERT INTO region_managers (region, manager_name) VALUES
    ('West', 'Sadie Pawthorne'),
    ('East', 'Chuck Magee'),
    ('Central', 'Roland Skaggs'),
    ('South', 'Cassandra Brandow');

SELECT o.order_id, o.region, o.sales, rm.manager_name
FROM orders AS o
INNER JOIN region_managers AS rm
    ON o.region = rm.region
LIMIT 10;

-- LEFT JOIN variant (keeps all orders even if a region had no manager row)
SELECT o.order_id, o.region, o.sales, rm.manager_name
FROM orders AS o
LEFT JOIN region_managers AS rm
    ON o.region = rm.region
LIMIT 10;


/* =====================================================================
   SECTION 2 — ADVANCED SQL (Day 9-10)
   Subqueries, CTEs (WITH), Window functions, Views
   ===================================================================== */

-- 2.1 Subquery in WHERE: orders with sales above the overall average
SELECT order_id, customer_name, sales
FROM orders
WHERE sales > (SELECT AVG(sales) FROM orders)
ORDER BY sales DESC
LIMIT 10;

-- 2.2 Subquery in FROM: average order value per customer, filtered
SELECT customer_name, avg_sales
FROM (
    SELECT customer_name, AVG(sales) AS avg_sales
    FROM orders
    GROUP BY customer_name
) AS customer_avg
WHERE avg_sales > 500
ORDER BY avg_sales DESC;

-- 2.3 CTE (WITH clause): monthly sales, then filter the CTE result
WITH monthly_sales AS (
    SELECT order_year, order_month, ROUND(SUM(sales), 2) AS total_sales
    FROM orders
    GROUP BY order_year, order_month
)
SELECT *
FROM monthly_sales
WHERE total_sales > 50000
ORDER BY order_year, order_month;

-- 2.4 CTE chaining: top customer per region
WITH customer_region_sales AS (
    SELECT region, customer_name, SUM(sales) AS total_sales
    FROM orders
    GROUP BY region, customer_name
),
ranked AS (
    SELECT region, customer_name, total_sales,
           RANK() OVER (PARTITION BY region ORDER BY total_sales DESC) AS rnk
    FROM customer_region_sales
)
SELECT region, customer_name, ROUND(total_sales, 2) AS total_sales
FROM ranked
WHERE rnk = 1;

-- 2.5 Window function: ROW_NUMBER — number each order within a customer,
-- most recent first
SELECT order_id, customer_name, order_date,
       ROW_NUMBER() OVER (PARTITION BY customer_name ORDER BY order_date DESC) AS order_seq
FROM orders;

-- 2.6 Window function: RANK — rank products by sales within each category
SELECT category, product_name, ROUND(SUM(sales), 2) AS product_sales,
       RANK() OVER (PARTITION BY category ORDER BY SUM(sales) DESC) AS sales_rank
FROM orders
GROUP BY category, product_name;

-- 2.7 Window function: LAG/LEAD — month-over-month sales change
WITH monthly AS (
    SELECT order_year, order_month, ROUND(SUM(sales), 2) AS total_sales
    FROM orders
    GROUP BY order_year, order_month
)
SELECT order_year, order_month, total_sales,
       LAG(total_sales) OVER (ORDER BY order_year, order_month) AS prev_month_sales,
       ROUND(total_sales - LAG(total_sales) OVER (ORDER BY order_year, order_month), 2) AS mom_change,
       LEAD(total_sales) OVER (ORDER BY order_year, order_month) AS next_month_sales
FROM monthly
ORDER BY order_year, order_month;

-- 2.8 Running total with a window function
WITH monthly AS (
    SELECT order_year, order_month, ROUND(SUM(sales), 2) AS total_sales
    FROM orders
    GROUP BY order_year, order_month
)
SELECT order_year, order_month, total_sales,
       ROUND(SUM(total_sales) OVER (ORDER BY order_year, order_month), 2) AS running_total
FROM monthly
ORDER BY order_year, order_month;

-- 2.9 VIEW: reusable query for category-level KPIs
DROP VIEW IF EXISTS vw_category_performance;
CREATE VIEW vw_category_performance AS
SELECT category,
       COUNT(DISTINCT order_id) AS num_orders,
       ROUND(SUM(sales), 2)     AS total_sales,
       ROUND(SUM(profit), 2)    AS total_profit,
       ROUND(AVG(discount), 3)  AS avg_discount
FROM orders
GROUP BY category;

SELECT * FROM vw_category_performance ORDER BY total_sales DESC;

-- 2.10 VIEW: reusable query for customer-level lifetime value
DROP VIEW IF EXISTS vw_customer_ltv;
CREATE VIEW vw_customer_ltv AS
SELECT customer_id, customer_name, segment,
       COUNT(DISTINCT order_id) AS num_orders,
       ROUND(SUM(sales), 2)     AS lifetime_sales,
       ROUND(SUM(profit), 2)    AS lifetime_profit
FROM orders
GROUP BY customer_id, customer_name, segment;

SELECT * FROM vw_customer_ltv ORDER BY lifetime_sales DESC LIMIT 10;


/* =====================================================================
   SECTION 3 — 10 BUSINESS QUESTIONS (Day 11-13)
   Each answered with a single, ready-to-run SQL query.
   ===================================================================== */

-- Q1: What are the top 5 products by total sales?
SELECT product_name, ROUND(SUM(sales), 2) AS total_sales
FROM orders
GROUP BY product_name
ORDER BY total_sales DESC
LIMIT 5;

-- Q2: What is the monthly sales trend across all years?
SELECT order_year, order_month, ROUND(SUM(sales), 2) AS total_sales
FROM orders
GROUP BY order_year, order_month
ORDER BY order_year, order_month;

-- Q3: How can customers be segmented by total spend (High/Medium/Low)?
SELECT customer_name,
       ROUND(SUM(sales), 2) AS total_spend,
       CASE
           WHEN SUM(sales) >= 5000 THEN 'High Value'
           WHEN SUM(sales) >= 1000 THEN 'Medium Value'
           ELSE 'Low Value'
       END AS spend_segment
FROM orders
GROUP BY customer_name
ORDER BY total_spend DESC;

-- Q4: Which sub-categories are most profitable, and which lose money?
SELECT sub_category,
       ROUND(SUM(sales), 2)  AS total_sales,
       ROUND(SUM(profit), 2) AS total_profit,
       ROUND(SUM(profit) * 100.0 / SUM(sales), 2) AS profit_margin_pct
FROM orders
GROUP BY sub_category
ORDER BY total_profit DESC;

-- Q5: Which region generates the most sales and profit?
SELECT region,
       ROUND(SUM(sales), 2)  AS total_sales,
       ROUND(SUM(profit), 2) AS total_profit
FROM orders
GROUP BY region
ORDER BY total_sales DESC;

-- Q6: What is the average shipping time by ship mode?
SELECT ship_mode, ROUND(AVG(shipping_days), 2) AS avg_shipping_days
FROM orders
GROUP BY ship_mode
ORDER BY avg_shipping_days;

-- Q7: Does higher discount correlate with lower profit? (discount bands)
SELECT
    CASE
        WHEN discount = 0 THEN '0% (no discount)'
        WHEN discount <= 0.2 THEN '1-20%'
        WHEN discount <= 0.4 THEN '21-40%'
        ELSE '40%+'
    END AS discount_band,
    COUNT(*) AS num_orders,
    ROUND(AVG(profit), 2) AS avg_profit,
    ROUND(SUM(profit), 2) AS total_profit
FROM orders
GROUP BY discount_band
ORDER BY discount_band;

-- Q8: Who are the top 10 customers by lifetime profit?
SELECT customer_name, ROUND(SUM(profit), 2) AS lifetime_profit
FROM orders
GROUP BY customer_name
ORDER BY lifetime_profit DESC
LIMIT 10;

-- Q9: Which state/city combinations drive the most sales?
SELECT state, city, ROUND(SUM(sales), 2) AS total_sales
FROM orders
GROUP BY state, city
ORDER BY total_sales DESC
LIMIT 10;

-- Q10: What is each segment's contribution to total company sales (%)?
SELECT segment,
       ROUND(SUM(sales), 2) AS segment_sales,
       ROUND(SUM(sales) * 100.0 / (SELECT SUM(sales) FROM orders), 2) AS pct_of_total_sales
FROM orders
GROUP BY segment
ORDER BY segment_sales DESC;

/* ===================================================================== 
   END OF FILE
   ===================================================================== */
