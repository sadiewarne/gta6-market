-- Step 4: make the results fairer.
--   (a) Combine launch week (Nov 18, 19, 20) into ONE event, because
--       back-to-back 3-day windows overlap and double-count the same days.
--   (b) Mark moves that happened alongside OTHER news (earnings, etc.),
--       so we don't credit them to GTA 6.
-- Run after 01-03:  python3 scripts/run_sql.py sql/04_robustness.sql

-- Other company news, entered by hand with a source for each.
CREATE OR REPLACE TABLE confounds AS
SELECT * FROM read_csv_auto('data/confounds.csv');

-- 4a. One row per event WINDOW. Most events cover a single day.
-- Launch week covers Nov 18-20 as one event.
CREATE OR REPLACE TABLE event_windows AS
SELECT event_id, event_type AS event_label, reaction_date AS first_date,
       reaction_date AS last_date, same_day_as_earnings
FROM events
WHERE event_type NOT IN ('reviews', 'launch', 'sales_announcement')
UNION ALL
SELECT 7, 'launch_week', DATE '2026-11-18', DATE '2026-11-20', false;

-- 4b. Turn the dates into trading-day numbers for each stock, then
-- add one day of padding on each side (day before, day after).
CREATE OR REPLACE TABLE window_days AS
SELECT w.event_id, w.event_label, w.same_day_as_earnings, f.ticker,
       f.day_num - 1 AS start_day,
       l.day_num + 1 AS end_day
FROM event_windows AS w
JOIN trading_days AS f ON f.date = w.first_date
JOIN trading_days AS l ON l.date = w.last_date AND l.ticker = f.ticker;

-- 4c. CAR over each window, with the window's start and end dates.
CREATE OR REPLACE TABLE window_car AS
SELECT d.event_id, d.event_label, d.same_day_as_earnings, d.ticker,
       MIN(t.date)            AS window_start,
       MAX(t.date)            AS window_end,
       COUNT(*)               AS n_days,
       SUM(t.abnormal_return) AS car
FROM window_days AS d
JOIN trading_days AS t
  ON t.ticker = d.ticker AND t.day_num BETWEEN d.start_day AND d.end_day
GROUP BY ALL;

-- 4d. Is the move unusual? Same test as step 3, but a longer window
-- has a bigger normal spread: daily_sd * sqrt(number of days).
-- Is there other news in the window? Check the confounds table,
-- and for Take-Two, whether the event shared a day with earnings.
CREATE OR REPLACE TABLE final_results AS
SELECT
    c.*,
    c.car / (v.daily_sd * SQRT(c.n_days)) AS t_stat,
    ABS(c.car / (v.daily_sd * SQRT(c.n_days))) > 2 AS unusual,
    (c.ticker = 'TTWO' AND c.same_day_as_earnings)
      OR EXISTS (SELECT 1 FROM confounds AS x
                 WHERE x.ticker = c.ticker
                   AND x.date BETWEEN c.window_start AND c.window_end) AS other_news
FROM window_car AS c
JOIN normal_volatility AS v USING (ticker);

-- RESULT 1: CAR (%) by event and company.
--   *  = unusually large move for that stock
--   !  = other news in the window, so GTA 6 can't take full credit
PIVOT (
    SELECT event_id, event_label, ticker,
           CAST(ROUND(car * 100, 1) AS VARCHAR)
           || CASE WHEN unusual THEN '*' ELSE '' END
           || CASE WHEN other_news THEN '!' ELSE '' END AS car_pct
    FROM final_results
)
ON ticker USING FIRST(car_pct)
GROUP BY event_id, event_label
ORDER BY event_id;

-- RESULT 2: unusual moves that have NO other explanation in our data.
-- These are the moves GTA 6 news could plausibly have caused.
SELECT ticker,
       COUNT(*) AS events,
       SUM(CASE WHEN unusual THEN 1 ELSE 0 END) AS unusual_moves,
       SUM(CASE WHEN unusual AND NOT other_news THEN 1 ELSE 0 END) AS unexplained_unusual
FROM final_results
GROUP BY ticker
ORDER BY unexplained_unusual DESC, unusual_moves DESC;

-- RESULT 3: list those unexplained unusual moves.
SELECT event_label, ticker, window_start, window_end,
       ROUND(car * 100, 1) AS car_pct, ROUND(t_stat, 1) AS t_stat
FROM final_results
WHERE unusual AND NOT other_news
ORDER BY ticker, window_start;
