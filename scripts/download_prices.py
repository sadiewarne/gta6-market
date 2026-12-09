"""Download daily stock prices into data/raw/prices.csv.

Run from the project folder:  python3 scripts/download_prices.py
This is the only Python step. Everything after this is SQL.

Note: EA is not included. It was taken private on Aug 4, 2026 and
delisted from NASDAQ, so its price history is no longer available
(and after the Sept 2025 buyout announcement it traded at the deal
price, not on GTA 6 news). Nintendo (NTDOY) is used as the rival
game company instead.
"""
import time
from pathlib import Path

import pandas as pd
import yfinance as yf

TICKERS = ["TTWO", "SONY", "MSFT", "GME", "NTDOY", "NVDA", "AMD", "SPY"]
START = "2023-01-01"
MIN_ROWS = 500  # a full download from 2023 should have ~985 trading days

out = Path(__file__).resolve().parent.parent / "data" / "raw" / "prices.csv"


def download_one(ticker, tries=3):
    """Download one ticker, retrying if Yahoo returns too little data."""
    for attempt in range(1, tries + 1):
        df = yf.download(ticker, start=START, auto_adjust=True,
                         progress=False, multi_level_index=False)
        if len(df) >= MIN_ROWS:
            df = df.reset_index()[["Date", "Close", "Volume"]]
            df.columns = ["date", "close", "volume"]
            df["date"] = df["date"].dt.date
            df["ticker"] = ticker
            return df.dropna(subset=["close"])
        print(f"  {ticker}: only {len(df)} rows on try {attempt}, retrying...")
        time.sleep(3 * attempt)
    return None


frames, failed = [], []
for t in TICKERS:
    print(f"Downloading {t}...")
    df = download_one(t)
    if df is None:
        failed.append(t)
    else:
        frames.append(df)

prices = pd.concat(frames)[["date", "ticker", "close", "volume"]]
prices = prices.sort_values(["ticker", "date"])
prices.to_csv(out, index=False)

print(f"\nSaved {len(prices):,} rows to {out}")
print(prices.groupby("ticker")["date"].agg(["min", "max", "count"]))
if failed:
    print(f"\nWARNING: these tickers failed: {failed}. Wait a minute and run again.")
