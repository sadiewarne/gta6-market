-- Step 2: daily returns and abnormal returns.
-- Run from the project folder:  python3 scripts/run_sql.py sql/02_returns.sql
-- (Run sql/01_load.sql first so the prices table exists.)

-- A "return" is the percent change in price from one trading day to the next:
--     return = (today's close - yesterday's close) / yesterday's close
--
-- LAG(close) looks back one row to get yesterday's close.
-- PARTITION BY ticker  -> look back within the same stock only
--                         (so TTWO's first day doesn't use AMD's last day)
-- ORDER BY date        -> "one row back" means the previous trading day
CREATE OR REPLACE TABLE daily_returns AS
SELECT
    date,
    ticker,
    close,
    LAG(close) OVER (PARTITION BY ticker ORDER BY date) AS prev_close,
    close / LAG(close) OVER (PARTITION BY ticker ORDER BY date) - 1 AS daily_return
FROM prices;

-- An "abnormal return" removes the market's move that day:
--     abnormal return = stock's return - SPY's return
-- If TTWO rose 5% on a day the whole market rose 1%, only 4% is
-- "about Take-Two". We join each stock to SPY on the same date.
CREATE OR REPLACE TABLE abnormal_returns AS
SELECT
    s.date,
    s.ticker,
    s.daily_return,
    m.daily_return                  AS market_return,
    s.daily_return - m.daily_return AS abnormal_return
FROM daily_returns AS s
JOIN daily_returns AS m
  ON m.date = s.date
 AND m.ticker = 'SPY'
WHERE s.ticker <> 'SPY'
  AND s.daily_return IS NOT NULL;

-- Check: TTWO on the reaction day of each GTA 6 event, in percent.
SELECT
    e.reaction_date,
    e.event_type,
    ROUND(a.daily_return * 100, 2)    AS ttwo_return_pct,
    ROUND(a.market_return * 100, 2)   AS spy_return_pct,
    ROUND(a.abnormal_return * 100, 2) AS abnormal_pct
FROM events AS e
JOIN abnormal_returns AS a
  ON a.date = e.reaction_date
 AND a.ticker = 'TTWO'
ORDER BY e.reaction_date;
