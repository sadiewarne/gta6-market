-- Step 3: cumulative abnormal returns (CAR) around each GTA 6 event,
-- for every company, plus a check of whether each move was unusually big.
-- Run after 01 and 02:  python3 scripts/run_sql.py sql/03_event_windows.sql

-- 3a. Number each stock's trading days 1, 2, 3, ...
-- We need this because "the day before" an event isn't always the
-- calendar day before (weekends and holidays have no trading).
CREATE OR REPLACE TABLE trading_days AS
SELECT
    date,
    ticker,
    abnormal_return,
    ROW_NUMBER() OVER (PARTITION BY ticker ORDER BY date) AS day_num
FROM abnormal_returns;

-- 3b. Find the trading-day number of each event, for each stock.
CREATE OR REPLACE TABLE event_days AS
SELECT e.event_id, e.event_type, e.reaction_date, e.same_day_as_earnings,
       t.ticker, t.day_num AS event_day_num
FROM events AS e
JOIN trading_days AS t ON t.date = e.reaction_date;

-- 3c. CAR = add up abnormal returns from 1 day before to 1 day after.
-- This catches news that leaked early or took a day to sink in.
CREATE OR REPLACE TABLE event_car AS
SELECT
    d.event_id, d.event_type, d.reaction_date, d.same_day_as_earnings, d.ticker,
    SUM(t.abnormal_return) AS car,
    COUNT(*)               AS days_in_window   -- should be 3
FROM event_days AS d
JOIN trading_days AS t
  ON t.ticker = d.ticker
 AND t.day_num BETWEEN d.event_day_num - 1 AND d.event_day_num + 1
GROUP BY ALL;

-- 3d. How much does each stock normally bounce around?
-- Standard deviation of abnormal returns on all days that are NOT
-- in an event window. Nvidia moving 3% is ordinary; Sony moving 3% isn't.
CREATE OR REPLACE TABLE normal_volatility AS
SELECT t.ticker, STDDEV(t.abnormal_return) AS daily_sd
FROM trading_days AS t
WHERE NOT EXISTS (
    SELECT 1 FROM event_days AS d
    WHERE d.ticker = t.ticker
      AND t.day_num BETWEEN d.event_day_num - 1 AND d.event_day_num + 1
)
GROUP BY t.ticker;

-- 3e. t-statistic = how many "normal-sized" 3-day moves this CAR is.
-- Rule of thumb: |t| above 2 means the move was unusually large.
-- (A 3-day window's normal spread is daily_sd * sqrt(3).)
CREATE OR REPLACE TABLE event_results AS
SELECT
    c.*,
    c.car / (v.daily_sd * SQRT(3))        AS t_stat,
    ABS(c.car / (v.daily_sd * SQRT(3))) > 2 AS unusual
FROM event_car AS c
JOIN normal_volatility AS v USING (ticker);

-- RESULT 1: CAR (in %) for every event and company.
-- A * marks moves that were unusually large for that stock.
PIVOT (
    SELECT reaction_date, event_type, ticker,
           CAST(ROUND(car * 100, 1) AS VARCHAR) || CASE WHEN unusual THEN '*' ELSE '' END AS car_pct
    FROM event_results
)
ON ticker USING FIRST(car_pct)
GROUP BY reaction_date, event_type
ORDER BY reaction_date;

-- RESULT 2: how often did each company react unusually to GTA 6 news?
SELECT
    ticker,
    COUNT(*)                         AS events,
    SUM(CASE WHEN unusual THEN 1 ELSE 0 END) AS unusual_moves,
    ROUND(AVG(ABS(t_stat)), 2)       AS avg_abs_t_stat
FROM event_results
GROUP BY ticker
ORDER BY avg_abs_t_stat DESC;
