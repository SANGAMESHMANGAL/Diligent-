"""
Ingest the synthetic e-commerce JSON datasets into a SQLite database.

Steps performed:
1. Discover all `synthetic_orders_batch_*.json` files in the current directory.
2. Load and normalise each JSON record.
3. Create the `ecommerce.db` database and ensure the `orders` table exists.
4. Insert all records using parameterised SQL statements.
5. Fetch and display the first five rows to verify the result.
"""

from __future__ import annotations

import glob
import json
import sqlite3
from sqlite3 import Connection, Error, Row
from typing import Iterable, List, Optional, Tuple

DB_NAME = "ecommerce.db"
DATA_GLOB = "synthetic_orders_batch_*.json"


def coerce_scalar(value):
    """
    Ensure the value is a scalar (not list/dict) suitable for database storage.

    - Lists: pick the first non-list element recursively, or return None.
    - Dicts: serialise to JSON string for traceability.
    """
    if isinstance(value, list):
        for item in value:
            coerced = coerce_scalar(item)
            if coerced is not None:
                return coerced
        return None
    if isinstance(value, dict):
        return json.dumps(value, ensure_ascii=False)
    return value


def discover_json_files(pattern: str) -> List[str]:
    """
    Return a sorted list of JSON files matching the provided glob pattern.

    Sorting keeps ingestion deterministic and easier to debug.
    """
    files = sorted(glob.glob(pattern))
    if not files:
        print(f"[WARN] No files matched pattern '{pattern}'.")
    else:
        print(f"[INFO] Found {len(files)} JSON file(s) to ingest.")
    return files


def load_records(file_paths: Iterable[str]) -> List[dict]:
    """
    Load JSON content from the supplied file paths and return a list of records.

    Each file is expected to contain an array of order dictionaries.
    """
    records: List[dict] = []
    for path in file_paths:
        print(f"[INFO] Loading '{path}'...")
        try:
            with open(path, "r", encoding="utf-8-sig") as handle:
                data = json.load(handle)
                if not isinstance(data, list):
                    raise ValueError("JSON root is not a list.")
                records.extend(data)
        except (json.JSONDecodeError, OSError, ValueError) as exc:
            print(f"[ERROR] Failed to load '{path}': {exc}")
    print(f"[INFO] Loaded {len(records)} total record(s).")
    return records


def normalise_record(record: dict) -> Optional[Tuple]:
    """
    Convert a raw JSON record into a tuple aligned with the database schema.

    Returns None if required keys are missing or values cannot be coerced.
    """
    required_keys = [
        "order_id",
        "customer_id",
        "customer_name",
        "customer_email",
        "product_id",
        "product_name",
        "category",
        "quantity",
        "price_per_unit",
        "total_amount",
        "payment_method",
        "order_date",
        "shipping_address",
        "city",
        "state",
        "delivery_status",
    ]

    missing = [key for key in required_keys if key not in record]
    if missing:
        print(f"[WARN] Skipping record missing keys: {missing}")
        return None

    try:
        quantity = int(record["quantity"])
        price_per_unit = float(record["price_per_unit"])
        total_amount = float(record["total_amount"])

        # rating is optional
        rating_raw = record.get("rating")
        rating = int(rating_raw) if rating_raw is not None else None
    except (TypeError, ValueError) as exc:
        print(f"[WARN] Skipping record '{record.get('order_id')}' due to invalid data: {exc}")
        return None

    product_name = coerce_scalar(record["product_name"])
    category = coerce_scalar(record["category"])
    payment_method = coerce_scalar(record["payment_method"])
    shipping_address = coerce_scalar(record["shipping_address"])
    city = coerce_scalar(record["city"])
    state = coerce_scalar(record["state"])
    delivery_status = coerce_scalar(record["delivery_status"])

    # Normalise to string to avoid issues with residual non-str scalars.
    def to_text(value):
        return None if value is None else str(value)

    return (
        record["order_id"],
        record["customer_id"],
        record["customer_name"],
        record["customer_email"],
        record["product_id"],
        to_text(product_name),
        to_text(category),
        quantity,
        price_per_unit,
        total_amount,
        to_text(payment_method),
        record["order_date"],
        to_text(shipping_address),
        to_text(city),
        to_text(state),
        to_text(delivery_status),
        rating,
    )


def normalise_records(records: Iterable[dict]) -> List[Tuple]:
    """Normalise all records, skipping any that fail validation."""
    normalised: List[Tuple] = []
    for record in records:
        row = normalise_record(record)
        if row is not None:
            normalised.append(row)
    print(f"[INFO] Prepared {len(normalised)} record(s) for insertion.")
    return normalised


def connect(db_name: str) -> Connection:
    """Create a SQLite connection with sensible defaults."""
    conn = sqlite3.connect(db_name)
    conn.row_factory = Row
    return conn


def table_exists(conn: Connection, table_name: str) -> bool:
    """Return True if the specified table already exists."""
    query = "SELECT name FROM sqlite_master WHERE type='table' AND name=?"
    result = conn.execute(query, (table_name,)).fetchone()
    exists = result is not None
    print(f"[DEBUG] Table '{table_name}' exists: {exists}")
    return exists


def ensure_orders_table(conn: Connection) -> None:
    """Create the orders table if it does not already exist."""
    if table_exists(conn, "orders"):
        print("[INFO] Table 'orders' already exists. Skipping creation.")
        return

    print("[INFO] Creating table 'orders'...")
    conn.execute(
        """
        CREATE TABLE orders (
            order_id TEXT PRIMARY KEY,
            customer_id TEXT,
            customer_name TEXT,
            customer_email TEXT,
            product_id TEXT,
            product_name TEXT,
            category TEXT,
            quantity INTEGER,
            price_per_unit REAL,
            total_amount REAL,
            payment_method TEXT,
            order_date TEXT,
            shipping_address TEXT,
            city TEXT,
            state TEXT,
            delivery_status TEXT,
            rating INTEGER
        )
        """
    )
    conn.commit()
    print("[INFO] Table 'orders' created successfully.")


def insert_orders_with_count(conn: Connection, rows: List[Tuple]) -> None:
    """
    Wrapper around insert_orders that avoids consuming the iterator twice.

    It also skips the insertion step entirely if there are no rows.
    """
    if not rows:
        print("[WARN] No rows available for insertion.")
        return

    sql = """
        INSERT OR REPLACE INTO orders (
            order_id,
            customer_id,
            customer_name,
            customer_email,
            product_id,
            product_name,
            category,
            quantity,
            price_per_unit,
            total_amount,
            payment_method,
            order_date,
            shipping_address,
            city,
            state,
            delivery_status,
            rating
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    """
    conn.executemany(sql, rows)
    conn.commit()
    print(f"[INFO] Inserted {len(rows)} record(s) into 'orders'.")


def preview_orders(conn: Connection, limit: int = 5) -> None:
    """Fetch and print the first `limit` rows from the orders table."""
    cursor = conn.execute(
        "SELECT * FROM orders ORDER BY order_date ASC LIMIT ?", (limit,)
    )
    rows = cursor.fetchall()
    print(f"[INFO] Previewing the first {len(rows)} record(s):")
    for idx, row in enumerate(rows, start=1):
        print(f"--- Row {idx} ---")
        for key in row.keys():
            print(f"{key}: {row[key]}")
        print()


def main() -> None:
    """Entry point for the ingestion workflow."""
    files = discover_json_files(DATA_GLOB)
    if not files:
        return

    raw_records = load_records(files)
    normalised_rows = normalise_records(raw_records)

    try:
        with connect(DB_NAME) as connection:
            ensure_orders_table(connection)
            insert_orders_with_count(connection, normalised_rows)
            preview_orders(connection)
    except Error as exc:
        print(f"[ERROR] SQLite operation failed: {exc}")
    except Exception as exc:  # Catch-all for unexpected issues
        print(f"[ERROR] Unexpected failure: {exc}")


if __name__ == "__main__":
    main()

