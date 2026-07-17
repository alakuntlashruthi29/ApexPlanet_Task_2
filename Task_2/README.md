# Task 2 — SQL for Data Extraction

**Timeline:** 7 Days | **Dataset:** Sample Superstore (9,994 orders)

## Objective
Master SQL queries for data extraction and analysis, then integrate SQL with Python for
automated, reusable business reporting.

## What's in this repo

| File | Description |
|---|---|
| `superstore_cleaned.csv` | Cleaned source data — snake_case columns, proper date types, no duplicates/nulls, plus derived columns (`order_year`, `order_month`, `shipping_days`, `profit_margin`) |
| `superstore.db` | Pre-built SQLite database (table `orders`, views `vw_category_performance` & `vw_customer_ltv`) |
| `sql_queries.sql` | All SQL: fundamentals (SELECT/WHERE/GROUP BY/HAVING/JOIN), advanced SQL (subqueries, CTEs, window functions, views), and 10 business questions |
| `db_utils.py` | Reusable Python + SQL utility module (SQLAlchemy engine, CSV loader, query runner, `.sql` script runner) |
| `python_sql_integration.ipynb` | Notebook: connects Python → SQLite via SQLAlchemy, runs queries with `pandas.read_sql()`, answers all 10 business questions |

## How it was built

### Day 7-8: SQL Fundamentals
Installed a local SQLite database, imported the cleaned dataset, and practiced
`SELECT`, `WHERE`, `ORDER BY`, `LIMIT`, `GROUP BY`, `HAVING`, and both `INNER JOIN`/`LEFT JOIN`
(using a small `region_managers` lookup table joined against `orders`).

### Day 9-10: Advanced SQL
Wrote subqueries (in `WHERE` and `FROM`), CTEs with the `WITH` clause (including chained
CTEs), window functions (`ROW_NUMBER`, `RANK`, `LAG`, `LEAD`, running totals), and two
reusable `VIEW`s for category and customer performance.

### Day 11-13: Python + SQL Integration
Connected Python to the database with `sqlalchemy`, executed SQL from a notebook using
`pandas.read_sql()`, answered 10 business questions, and packaged the whole workflow into a
reusable `db_utils.py` script.

## Quick start

```bash
pip install sqlalchemy pandas
python db_utils.py          # loads the CSV into superstore.db and prints a quick sales summary
jupyter notebook python_sql_integration.ipynb
```

```python
from db_utils import get_engine, load_csv_to_db, run_query, run_sql_file

engine = get_engine("superstore.db")
load_csv_to_db(engine, "superstore_cleaned.csv", "orders")
run_sql_file(engine, "sql_queries.sql")          # creates views + runs every query in the file

top_products = run_query(engine, "SELECT product_name, SUM(sales) AS total_sales "
                                  "FROM orders GROUP BY product_name "
                                  "ORDER BY total_sales DESC LIMIT 5;")
print(top_products)
```

## 10 Business Questions Answered
1. Top 5 products by total sales
2. Monthly sales trend
3. Customer segmentation by spend (High/Medium/Low)
4. Most / least profitable sub-categories
5. Sales & profit by region
6. Average shipping time by ship mode
7. Discount vs. profit relationship
8. Top 10 customers by lifetime profit
9. Best-performing state/city combinations
10. Segment contribution to total sales (%)

## Key Insights
- **Technology** is the highest-margin category despite not having the most orders.
- **Tables** and **Bookcases** are consistent loss-makers.
- Profit turns negative once discounts exceed roughly **20%**.
- The **West** region leads in both sales and profit.
- The **Consumer** segment drives just over half of total revenue.

---
`#SQL #DataAnalytics #Python #SQLAlchemy` — built as part of the ApexPlanet Software Pvt. Ltd. internship task series.
