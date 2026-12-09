"""Download daily stock prices into data/raw/prices.csv.

Run from the project folder:  python3 scripts/download_prices.py
This is the only Python step. Everything after this is SQL.
"""
from pathlib import Path

import yfinance as yf

TICKERS = ["TTWO", "SONY", "MSFT", "GME", "EA", "NVDA", "AMD", "SPY"]
START = "2023-01-01"

out = Path(__file__).resolve().parent.parent / "data" / "raw" / "prices.csv"

# auto_adjust=True adjusts prices for stock splits and dividends,
# so day-to-day returns are accurate.
data = yf.download(TICKERS, start=START, auto_adjust=True, progress=False)

# Reshape from "one column per ticker" to "one row per ticker per day"
# (long format), which is much easier to work with in SQL.
long = (
    data[["Close", "Volume"]]
    .stack(level=1, future_stack=True)
    .reset_index()
    .rename(columns={"Date": "date", "Ticker": "ticker",
                     "Close": "close", "Volume": "volume"})
    .dropna(subset=["close"])
)
long["date"] = long["date"].dt.date
long = long[["date", "ticker", "close", "volume"]].sort_values(["ticker", "date"])
long.to_csv(out, index=False)

print(f"Saved {len(long):,} rows to {out}")
print(long.groupby("ticker")["date"].agg(["min", "max", "count"]))
