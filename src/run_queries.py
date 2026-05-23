"""
Execute every query in /queries against the SQLite database,
print results as tables, and export each result to /outputs as CSV.
"""
import sqlite3
import os
import csv
from pathlib import Path
from tabulate import tabulate

ROOT    = Path(__file__).parent.parent
DB_PATH = ROOT / "data" / "recruitment.db"
QUERIES = sorted((ROOT / "queries").glob("*.sql"))
OUT_DIR = ROOT / "outputs"
OUT_DIR.mkdir(exist_ok=True)


def run_query(cur: sqlite3.Cursor, sql: str) -> tuple[list[str], list[tuple]]:
    cur.execute(sql)
    cols = [d[0] for d in cur.description]
    rows = cur.fetchall()
    return cols, rows


def main() -> None:
    if not DB_PATH.exists():
        raise FileNotFoundError(
            f"Database not found at {DB_PATH}.\n"
            "Run:  python data/generate_dataset.py"
        )

    con = sqlite3.connect(DB_PATH)
    cur = con.cursor()

    for qfile in QUERIES:
        sql = qfile.read_text()
        # Strip comments for header display
        title_line = next(
            (ln.lstrip("- ").strip() for ln in sql.splitlines() if "Query" in ln),
            qfile.stem,
        )
        print(f"\n{'─' * 70}")
        print(f"  {title_line}")
        print(f"{'─' * 70}")

        try:
            cols, rows = run_query(cur, sql)
            # Console output (capped at 20 rows)
            print(tabulate(rows[:20], headers=cols, tablefmt="rounded_outline",
                           floatfmt=".1f", maxcolwidths=30))
            if len(rows) > 20:
                print(f"  … {len(rows) - 20} more rows")

            # Export to CSV
            out_path = OUT_DIR / f"{qfile.stem}.csv"
            with open(out_path, "w", newline="") as f:
                writer = csv.writer(f)
                writer.writerow(cols)
                writer.writerows(rows)
            print(f"  ✓ Exported → {out_path.name}")

        except Exception as exc:
            print(f"  ✗ ERROR: {exc}")

    con.close()
    print(f"\n✓ All queries complete. Results in {OUT_DIR}/")


if __name__ == "__main__":
    main()
