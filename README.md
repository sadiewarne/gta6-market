# Did GTA 6 Move the Market?

A study of how *Grand Theft Auto VI* release and news affected stock prices,
built in SQL.

## Research question
Did GTA 6 news move the market beyond Take-Two? How big were the
reactions to the two delays and the Nov 19, 2026 launch?

## Data
- **Daily stock prices** (2023 to present) from Yahoo Finance via `yfinance`:
  - TTWO (Take-Two, publisher of GTA 6)
  - Related companies: SONY, MSFT, GME,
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
python3 scripts/run_sql.py sql/02_returns.sql
python3 scripts/run_sql.py sql/03_event_windows.sql
python3 scripts/run_sql.py sql/04_robustness.sql
python3 scripts/make_chart.py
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

![Take-Two share price with GTA 6 milestones](outputs/ttwo_gta6_timeline.png)

**Short answer: GTA 6 news did not spread to related companies, and even
for Take-Two, most big reactions are tangled up with earnings reports.**

**Take-Two reacted, but mostly on just earnings days.** Take-Two had an unusually
large move, more than twice its normal 3-day swing, around 4 of the 7 GTA 6
events. 3 of those 4 were announced on the same day as quarterly
earnings, so the GTA 6 effect can't be separated from the financial results:

| Event | Take-Two CAR (3-day) | Same day as earnings? |
|---|---|---|
| Trailer announced (Nov 2023) | +9.1% | Yes |
| Delay to Nov 2026 (Nov 2025) | -8.7% | Yes |
| Release date confirmed (May 2026) | -8.1% | Yes |
| Pre-order leak (May 2026) | +7.1% | No |

**The most conclusive test was the May 2025 delay** (announced on a Friday morning,
no earnings that day). Take-Two fell about 8% that day, more than the whole
market, but slightly recovered, leaving -4.8% over three days, which isn't
unusual for this stock specifically. The market's first reaction was strong but didn't seriously last.

**Launch week barely moved Take-Two overall** (+0.6% from Nov 17 to Nov 23,
2026), despite the record $3.79B day-one sales. The stock rose when reviews
eventually came out, then gave the gain back during an unpredictable week for the entire market.

**Related companies didn't react in any consistent way.** Sony, Microsoft,
GameStop, Nintendo, Nvidia, and AMD moved in different directions on
different events. Every unusually big move among them had another
explanation (`data/confounds.csv`), such as Microsoft's and Nvidia's
earnings. There was one exception which was Nintendo. Nintendo fell 9% around the release-date confirmation, which this project's data couldn't relevantly identify.

**Takeaway:** a simple analysis makes GTA 6 look like a big market mover.
Checking for other news in the same window using SQL shows the clearly GTA 6-driven
effect is much smaller, and limited to just Take-Two.

## Limitations
- Event studies show what moved around a date, not what actually caused it.
- Several GTA 6 announcements came with earnings reports, which can't be separated.
- Abnormal returns subtract the whole market's move (SPY) one-for-one;
  a fuller model would adjust for how sensitive each stock is to the market.
- NTDOY is a US-traded receipt for a Japanese stock, so it also reflects the
  yen and Tokyo trading hours.
- Launch week coincided with large market-wide swings (SPY fell 3.6% on
  Nov 20, 2026 and rose 4.7% on Nov 23).
