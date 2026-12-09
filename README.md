# Did GTA 6 Move the Market?

An event study of how *Grand Theft Auto VI* news affected stock prices,
built in SQL (DuckDB).

## Research question
Did GTA 6 news move the market beyond Take-Two? How big were the
reactions to the two delays, the Nov 19, 2026 launch,
and did they spread to other related companies other than Take-Two?

## Data
- **Daily stock prices** (2023 to present) from Yahoo Finance via `yfinance`:
  - TTWO (Take-Two, publisher of GTA 6)
  - Related companies: SONY, MSFT, GME (game retail),
    NTDOY, NVDA, AMD
  - EA was dropped: it went private and was delisted in Aug 2026.
  - SPY (S&P 500) as the market benchmark
- **GTA 6 events** (`data/events.csv`): trailers, delays, release-date
  confirmation, launch, and sales announcement, each with a source link.

## Method
1. Daily return for each stock: today's close vs yesterday's close.
2. **Abnormal return** = stock's return minus the market's SPY return
   that day, so a GTA 6 effect isn't mistaken with the general market's move.
3. **Cumulative abnormal return (CAR)** = abnormal returns added up from
   the day before to the day after each event.
4. Compare CARs across event types and companies.

Events announced on the same day as quarterly earnings are flagged
(`same_day_as_earnings`), since those reactions mix GTA 6 news with
other financial results.

## How to run
```
pip install -r requirements.txt
python3 scripts/download_prices.py
python3 scripts/run_sql.py sql/01_load.sql
```

## Project structure
```
data/events.csv          GTA 6 milestones with sources
data/raw/prices.csv      downloaded daily prices
scripts/                 download script and SQL runner
sql/                     analysis queries, run in order
outputs/                 charts and result tables
```

## Findings
*Coming soon.*
