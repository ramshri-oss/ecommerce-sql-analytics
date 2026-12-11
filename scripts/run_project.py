"""RetailPulse E-Commerce SQL Analytics runner and automated verification suite."""

from __future__ import annotations

import argparse
import re
import sqlite3
from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parent.parent
SQL_DIR = ROOT_DIR / "sql"


def format_table(columns: list[str], rows: list[tuple]) -> str:
    """Format query results as a clean ASCII table without external dependencies."""
    if not columns:
        return "(no columns)"
    str_rows = [[("NULL" if val is None else str(val)) for val in row] for row in rows]
    widths = [len(col) for col in columns]
    for row in str_rows:
        for i, cell in enumerate(row):
            widths[i] = max(widths[i], len(cell))

    sep = "+-" + "-+-".join("-" * w for w in widths) + "-+"
    header = "| " + " | ".join(col.ljust(widths[i]) for i, col in enumerate(columns)) + " |"
    lines = [sep, header, sep]
    for row in str_rows:
        lines.append("| " + " | ".join(cell.ljust(widths[i]) for i, cell in enumerate(row)) + " |")
    lines.append(sep)
    return "\n".join(lines)


def parse_labeled_queries(sql_text: str) -> list[tuple[str, str]]:
    """Split SQL file into (title, sql) pairs using '-- [Qxx]' section markers."""
    pattern = re.compile(r"^--\s*\[(Q\d+)\]\s*(.+)$", re.MULTILINE)
    matches = list(pattern.finditer(sql_text))
    queries: list[tuple[str, str]] = []
    for idx, match in enumerate(matches):
        start = match.end()
        end = matches[idx + 1].start() if idx + 1 < len(matches) else len(sql_text)
        title = f"[{match.group(1)}] {match.group(2).strip()}"
        stmt = sql_text[start:end].strip()
        if stmt:
            queries.append((title, stmt))
    return queries


def build_database(conn: sqlite3.Connection) -> None:
    """Execute schema, seed data, and views/triggers scripts in order."""
    conn.execute("PRAGMA foreign_keys = ON;")
    for filename in ("01_schema.sql", "02_seed_data.sql", "03_views_and_triggers.sql"):
        sql_script = (SQL_DIR / filename).read_text(encoding="utf-8")
        conn.executescript(sql_script)


def run_business_queries(conn: sqlite3.Connection, verbose: bool = True) -> dict[str, list[tuple]]:
    """Run all labeled queries from 04_business_queries.sql and return results."""
    sql_text = (SQL_DIR / "04_business_queries.sql").read_text(encoding="utf-8")
    results: dict[str, list[tuple]] = {}
    for title, stmt in parse_labeled_queries(sql_text):
        cursor = conn.execute(stmt)
        columns = [desc[0] for desc in (cursor.description or [])]
        rows = cursor.fetchall()
        key = title.split("]", 1)[0].lstrip("[")
        results[key] = rows
        if verbose:
            print(f"\n=== {title} ({len(rows)} rows) ===")
            print(format_table(columns, rows))
    return results


def run_verification_suite(conn: sqlite3.Connection, verbose: bool = True) -> None:
    """Verify analytics invariants, triggers, transactions, and index query plan."""
    results = run_business_queries(conn, verbose=False)

    # 1. Verify expected query row counts & business invariants
    assert len(results["Q01"]) == 6, f"Expected 6 months in Q01, got {len(results['Q01'])}"
    assert len(results["Q02"]) == 5, "Expected top 5 products in Q02"
    assert len(results["Q03"]) == 2, "Expected 1 unsold product + 1 inactive customer in Q03"
    assert results["Q11"][0][0] == 16, "Order 16 (PENDING) should appear in reconciliation check"

    # 2. Verify low-stock view returns expected products (stock <= 15)
    low_stock = conn.execute("SELECT sku, stock_qty FROM vw_low_stock_alerts").fetchall()
    assert len(low_stock) == 3, f"Expected 3 low-stock products, got {low_stock}"

    # 3. Verify oversell prevention trigger aborts invalid quantity
    before_stock = conn.execute("SELECT stock_qty FROM products WHERE product_id = 4").fetchone()[0]
    oversell_blocked = False
    try:
        conn.execute("BEGIN")
        conn.execute(
            "INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES (16, 4, 999, 2799.00)"
        )
    except sqlite3.IntegrityError as exc:
        conn.rollback()
        oversell_blocked = "Insufficient stock" in str(exc)
    assert oversell_blocked, "Expected trg_prevent_oversell to block quantity > stock_qty"
    after_rollback_stock = conn.execute("SELECT stock_qty FROM products WHERE product_id = 4").fetchone()[0]
    assert after_rollback_stock == before_stock, "Stock must remain unchanged after ROLLBACK"

    # 4. Run 05_transactions_and_optimization.sql (atomic order placement + query plan)
    tx_sql = (SQL_DIR / "05_transactions_and_optimization.sql").read_text(encoding="utf-8")
    explain_idx = tx_sql.index("EXPLAIN QUERY PLAN")
    conn.executescript(tx_sql[:explain_idx])

    new_stock = conn.execute("SELECT stock_qty FROM products WHERE product_id = 12").fetchone()[0]
    assert new_stock == 10, f"Expected product 12 stock to drop from 12 to 10, got {new_stock}"

    audit_rows = conn.execute(
        "SELECT change_qty, reason FROM inventory_audit WHERE product_id = 12"
    ).fetchall()
    assert audit_rows == [(-2, "ORDER_PLACED: order_id=100")], f"Unexpected audit rows: {audit_rows}"

    # 5. Verify cancellation trigger restores stock and logs audit entry
    conn.execute("UPDATE orders SET order_status = 'CANCELLED' WHERE order_id = 100")
    restored_stock = conn.execute("SELECT stock_qty FROM products WHERE product_id = 12").fetchone()[0]
    assert restored_stock == 12, f"Expected restored stock 12, got {restored_stock}"

    # 6. Verify index usage via EXPLAIN QUERY PLAN
    plan_rows = conn.execute(tx_sql[explain_idx:]).fetchall()
    plan_text = " ".join(str(r) for r in plan_rows)
    assert "idx_orders_customer_date" in plan_text, f"Expected index usage in query plan, got: {plan_text}"

    if verbose:
        print("\n=== [CHECK] Query Plan Verification ===")
        for row in plan_rows:
            print(" ", row)
        print("\nAll verification checks passed (queries, views, triggers, ACID rollback, index plan).")


def main() -> None:
    parser = argparse.ArgumentParser(description="Run RetailPulse SQL analytics and tests.")
    parser.add_argument("--db", default=":memory:", help="SQLite file path (default: :memory:)")
    parser.add_argument("--quiet", action="store_true", help="Run verification only without printing tables")
    args = parser.parse_args()

    if args.db != ":memory:":
        db_path = Path(args.db)
        if db_path.exists():
            db_path.unlink()

    with sqlite3.connect(args.db) as conn:
        build_database(conn)
        if not args.quiet:
            print("=== [VIEW] Low Stock Replenishment Alerts ===")
            cur = conn.execute("SELECT * FROM vw_low_stock_alerts")
            print(format_table([d[0] for d in cur.description], cur.fetchall()))
            run_business_queries(conn, verbose=True)
        run_verification_suite(conn, verbose=True)


if __name__ == "__main__":
    main()
