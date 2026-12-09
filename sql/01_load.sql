-- Step 1: load the raw CSVs into DuckDB tables.
-- Run from the project folder:  python3 scripts/run_sql.py sql/01_load.sql

-- Daily prices: one row per ticker per trading day.
CREATE OR REPLACE TABLE prices AS
SELECT
    CAST(date AS DATE)    AS date,
    ticker,
    CAST(close AS DOUBLE) AS close,
    CAST(volume AS BIGINT) AS volume
FROM read_csv_auto('data/raw/prices.csv');

-- GTA 6 milestones, entered by hand with a source for each.
CREATE OR REPLACE TABLE events AS
SELECT * FROM read_csv_auto('data/events.csv');

-- Sanity checks: did everything load?
SELECT ticker, MIN(date) AS first_day, MAX(date) AS last_day, COUNT(*) AS trading_days
FROM prices
GROUP BY ticker
ORDER BY ticker;

SELECT event_id, reaction_date, event_type, same_day_as_earnings
FROM events
ORDER BY reaction_date;
