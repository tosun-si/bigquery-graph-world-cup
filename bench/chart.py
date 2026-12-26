import csv, statistics, sys
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import FuncFormatter

src, out = sys.argv[1], sys.argv[2]
rows = list(csv.DictReader(open(src)))
data = {}
for r in rows:
    if r["status"] != "OK": continue
    data.setdefault(r["label"], {}).setdefault(int(r["depth"]), []).append((float(r["elapsed_s"]), float(r["slot_ms"])))

series = [("sql", "Recursive CTE", "#257de0", "o"), ("bfs", "BFS script", "#f47230", "s"),
          ("gql", "GQL (hand-written graph)", "#00b894", "D"), ("dataform_view", "GQL (Dataform graph)", "#f2a600", "^")]
ink, ink2, grid = "#1f1f1f", "#6b6b6b", "#e6e6e6"
plt.rcParams.update({"font.size": 11, "axes.edgecolor": ink2, "axes.labelcolor": ink, "xtick.color": ink2, "ytick.color": ink2})
fig, (a1, a2) = plt.subplots(1, 2, figsize=(12, 5.2))
for key, name, color, m in series:
    d = data[key]; xs = sorted(d)
    el = [statistics.median(v[0] for v in d[x]) for x in xs]
    sl = [statistics.median(v[1] for v in d[x]) for x in xs]
    ms, mew = (12, 1) if len(xs) == 1 else (8, 2)
    a1.plot(xs, el, color=color, lw=2, marker=m, ms=ms, markeredgecolor="white", markeredgewidth=mew, label=name)
    a2.plot(xs, sl, color=color, lw=2, marker=m, ms=ms, markeredgecolor="white", markeredgewidth=mew, label=name)
    if len(xs) == 1:
        for ax, y in ((a1, el[0]), (a2, sl[0])):
            ax.annotate("Dataform graph", (xs[0], y), xytext=(0, -14), textcoords="offset points", ha="right", va="top", color=ink, fontsize=10)
# recursive CTE failure at depth 5 (from the ERROR row)
fail = [r for r in rows if r["label"] == "sql" and r["status"] != "OK"][0]
fe, fs = float(fail["elapsed_s"]), float(fail["slot_ms"])
for ax, y in ((a1, fe), (a2, fs)):
    ax.plot([4, 5], [ax.lines[0].get_ydata()[-1], y], color="#257de0", lw=2, ls="--")
    ax.plot(5, y, marker="X", ms=11, color="#257de0", markeredgecolor="white", markeredgewidth=2)
a1.annotate(f"failed after {fe:.0f} s", (5, fe), xytext=(-10, 0), textcoords="offset points", ha="right", va="center", color=ink)
a2.annotate(f"failed: {fs/1e6:.0f} M slot ms", (5, fs), xytext=(-10, 0), textcoords="offset points", ha="right", va="center", color=ink)
a1.set_yscale("log"); a2.set_yscale("log")
a1.yaxis.set_major_formatter(FuncFormatter(lambda v, _: f"{v:g} s"))
a2.yaxis.set_major_formatter(FuncFormatter(lambda v, _: f"{v/1e6:g} M" if v >= 1e6 else f"{v/1e3:g} k"))
for ax, t in ((a1, "Elapsed time (log scale)"), (a2, "Slot ms (log scale)")):
    ax.set_title(t, loc="left", color=ink, fontsize=13, fontweight="bold")
    ax.set_xlabel("max depth (hops from Mbappé)"); ax.set_xticks([1, 2, 3, 4, 5])
    ax.grid(axis="y", color=grid, lw=1); ax.set_axisbelow(True)
    for s in ("top", "right"): ax.spines[s].set_visible(False)
a1.legend(frameon=False, loc="upper left")
fig.suptitle("Mbappé number on BigQuery: same answer, four implementations", x=0.01, ha="left", fontsize=14, color=ink)
fig.text(0.01, 0.01, "BigQuery europe-west1, on-demand, no cache. GQL: median of 3 runs. Recursive CTE and BFS: 1 run per depth. Dataform graph: median of 3 runs, depth 5 only.", fontsize=9, color=ink2)
fig.tight_layout(rect=(0, 0.03, 1, 0.95))
fig.savefig(out, dpi=150, facecolor="white")
