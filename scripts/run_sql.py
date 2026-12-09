"""Run a .sql file against the project database and print the results.

Usage (from the project folder):
    python3 scripts/run_sql.py sql/01_load.sql
"""
import sys
from pathlib import Path

import duckdb

if len(sys.argv) != 2:
    sys.exit("Usage: python3 scripts/run_sql.py path/to/file.sql")

root = Path(__file__).resolve().parent.parent
con = duckdb.connect(str(root / "gta6.duckdb"))

sql = Path(sys.argv[1]).read_text()
# Remove "--" comments first (so a ";" inside a comment can't split a
# statement), then run each statement in order and print any results.
sql = "\n".join(line.split("--")[0] for line in sql.splitlines())
for stmt in [s.strip() for s in sql.split(";") if s.strip()]:
    result = con.sql(stmt)
    if result is not None:
        result.show(max_rows=40, max_width=200)
con.close()
