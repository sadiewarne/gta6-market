"""Chart: Take-Two's share price with GTA 6 milestones marked.

Run from the project folder:  python3 scripts/make_chart.py
Saves outputs/ttwo_gta6_timeline.png
"""
from pathlib import Path

import matplotlib.pyplot as plt
import matplotlib.dates as mdates
import pandas as pd

root = Path(__file__).resolve().parent.parent
prices = pd.read_csv(root / "data/raw/prices.csv", parse_dates=["date"])
events = pd.read_csv(root / "data/events.csv", parse_dates=["reaction_date"])
ttwo = prices[prices["ticker"] == "TTWO"].set_index("date")["close"]

BLUE, INK, MUTED, GRID = "#257de0", "#191919", "#666666", "#e6e6e6"

# Events that are days apart are grouped under one label so text doesn't overlap.
labels = [
    # (event ids, label, label offset in points: (x, y))
    ([1, 2], "First trailer", (0, 28)),
    ([3], "Delay to\nMay 2026", (0, -40)),
    ([4], "Delay to\nNov 2026", (0, -40)),
    ([5, 6], "Leak, then\ndate confirmed", (-10, 32)),
    ([7, 8, 9], "Launch\nweek", (0, -40)),
]

fig, ax = plt.subplots(figsize=(10, 5), dpi=200)
ax.plot(ttwo.index, ttwo.values, color=BLUE, linewidth=2, zorder=2)

for ids, text, offset in labels:
    group = events[events["event_id"].isin(ids)]
    for _, e in group.iterrows():
        price = ttwo.asof(e["reaction_date"])
        earnings = str(e["same_day_as_earnings"]).lower() == "true"
        # Filled dot = GTA 6 news alone. Hollow dot = announced with earnings.
        ax.scatter(e["reaction_date"], price, s=64, zorder=3,
                   facecolor="white" if earnings else BLUE,
                   edgecolor=BLUE, linewidth=2)
    anchor = group.iloc[0]
    ax.annotate(text, xy=(anchor["reaction_date"], ttwo.asof(anchor["reaction_date"])),
                xytext=offset, textcoords="offset points", ha="center",
                va="bottom" if offset[1] > 0 else "top", fontsize=9, color=INK,
                arrowprops=dict(arrowstyle="-", color=MUTED, linewidth=0.8))

ax.set_title("Take-Two (TTWO) share price and GTA 6 milestones, 2023–2026",
             loc="left", fontsize=13, color=INK, pad=24)
ax.text(0, 1.02, "Filled dot: GTA 6 news alone.  Hollow dot: announced on the same "
        "day as quarterly earnings.  Prices adjusted for splits and dividends.",
        transform=ax.transAxes, fontsize=8.5, color=MUTED)
ax.set_ylabel("Closing price (USD)", color=MUTED, fontsize=9)
ax.yaxis.set_major_formatter(lambda v, _: f"${v:,.0f}")
ax.xaxis.set_major_locator(mdates.MonthLocator(bymonth=[1, 7]))
ax.xaxis.set_major_formatter(mdates.DateFormatter("%b %Y"))
ax.grid(axis="y", color=GRID, linewidth=0.8)
ax.set_axisbelow(True)
for side in ["top", "right", "left"]:
    ax.spines[side].set_visible(False)
ax.spines["bottom"].set_color(MUTED)
ax.tick_params(colors=MUTED, labelsize=9, length=0)
ax.margins(y=0.2)

fig.tight_layout()
out = root / "outputs/ttwo_gta6_timeline.png"
fig.savefig(out, facecolor="white")
print(f"Saved {out}")
