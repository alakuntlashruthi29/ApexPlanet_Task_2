from pathlib import Path
import pandas as pd
from sqlalchemy import create_engine, text
from sqlalchemy.engine import Engine


def get_engine(db_path: str = "superstore.db", echo: bool = False) -> Engine:
    return create_engine(f"sqlite:///{db_path}", echo=echo)


def load_csv_to_db(engine: Engine, csv_path: str, table_name: str = "orders",
                    if_exists: str = "replace") -> int:
    df = pd.read_csv(csv_path, parse_dates=["order_date", "ship_date"])
    df.to_sql(table_name, engine, if_exists=if_exists, index=False)
    return len(df)


def run_query(engine: Engine, sql: str) -> pd.DataFrame:
    return pd.read_sql(text(sql), engine)


def run_sql_file(engine: Engine, sql_path: str) -> None:
    import re

    script = Path(sql_path).read_text()
    script = re.sub(r"/\*.*?\*/", "", script, flags=re.DOTALL)  # block comments
    script = re.sub(r"--[^\n]*", "", script)                     # line comments

    statements = [s.strip() for s in script.split(";") if s.strip()]

    with engine.begin() as conn:
        for stmt in statements:
            conn.execute(text(stmt))


def table_info(engine: Engine, table_name: str = "orders") -> pd.DataFrame:
    """Quick helper: show column names/types for a table (SQLite)."""
    return run_query(engine, f"PRAGMA table_info({table_name});")


if __name__ == "__main__":
    # Simple smoke test / demo when run directly: python db_utils.py
    engine = get_engine("superstore.db")
    rows = load_csv_to_db(engine, "superstore_cleaned.csv", "orders")
    print(f"Loaded {rows} rows into 'orders' table.")

    sample = run_query(engine, "SELECT category, ROUND(SUM(sales),2) AS total_sales "
                                "FROM orders GROUP BY category ORDER BY total_sales DESC;")
    print(sample)
