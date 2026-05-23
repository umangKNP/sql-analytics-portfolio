"""
Generate publication-quality charts from query outputs.
Saves PNG files to /outputs/.
"""
import sqlite3
import pandas as pd
import matplotlib.pyplot as plt
import matplotlib.ticker as mticker
import seaborn as sns
from pathlib import Path

ROOT    = Path(__file__).parent.parent
DB_PATH = ROOT / "data" / "recruitment.db"
OUT_DIR = ROOT / "outputs"
OUT_DIR.mkdir(exist_ok=True)

# ── Style ──────────────────────────────────────────────────────────────────────
plt.rcParams.update({
    "figure.facecolor": "#0d1117",
    "axes.facecolor":   "#0d1117",
    "axes.edgecolor":   "#30363d",
    "axes.labelcolor":  "#c9d1d9",
    "xtick.color":      "#8b949e",
    "ytick.color":      "#8b949e",
    "text.color":       "#c9d1d9",
    "grid.color":       "#21262d",
    "grid.alpha":       0.6,
    "font.family":      "DejaVu Sans",
    "font.size":        10,
})

ACCENT  = "#818cf8"
GREEN   = "#4ade80"
AMBER   = "#f59e0b"
PINK    = "#f472b6"
PALETTE = [ACCENT, GREEN, AMBER, PINK, "#38bdf8", "#a78bfa"]


def get_con() -> sqlite3.Connection:
    return sqlite3.connect(DB_PATH)


# ── Chart 1: Funnel ────────────────────────────────────────────────────────────
def chart_funnel(con: sqlite3.Connection) -> None:
    sql = """
    SELECT
        'Applications'   AS stage, COUNT(*) AS n FROM applications
    UNION ALL
    SELECT 'Reached Interview',
        COUNT(*) FILTER (WHERE status IN ('Progressed','Offered','Hired'))
    FROM applications
    UNION ALL
    SELECT 'Received Offer',
        COUNT(*) FILTER (WHERE status IN ('Offered','Hired'))
    FROM applications
    UNION ALL
    SELECT 'Hired', COUNT(*) FILTER (WHERE status = 'Hired')
    FROM applications
    """
    df = pd.read_sql(sql, con)

    fig, ax = plt.subplots(figsize=(8, 5))
    bars = ax.barh(df["stage"][::-1], df["n"][::-1], color=ACCENT, height=0.55)
    ax.bar_label(bars, fmt="%d", padding=6, color="#c9d1d9", fontsize=11)

    # Conversion labels
    total = df["n"].iloc[0]
    for i, row in df[::-1].reset_index().iterrows():
        pct = row["n"] / total * 100
        if i > 0:
            ax.text(row["n"] / 2, i, f"{pct:.1f}%", ha="center", va="center",
                    color="#0d1117", fontsize=9, fontweight="bold")

    ax.set_xlabel("Count", labelpad=10)
    ax.set_title("Recruitment Funnel — Conversion by Stage", pad=14,
                 fontsize=14, fontweight="bold", color="white")
    ax.grid(axis="x", linestyle="--")
    ax.spines[:].set_visible(False)
    fig.tight_layout()
    fig.savefig(OUT_DIR / "chart_01_funnel.png", dpi=150, bbox_inches="tight")
    plt.close()
    print("✓ chart_01_funnel.png")


# ── Chart 2: Monthly trend + rolling average ──────────────────────────────────
def chart_monthly_trend(con: sqlite3.Connection) -> None:
    sql = """
    SELECT
        STRFTIME('%Y-%m', applied_date) AS month,
        COUNT(*) AS applications,
        COUNT(*) FILTER (WHERE status IN ('Offered','Hired')) AS offers
    FROM applications
    GROUP BY month
    ORDER BY month
    """
    df = pd.read_sql(sql, con)
    df["rolling"] = df["applications"].rolling(3).mean()
    df["offer_rate"] = df["offers"] / df["applications"] * 100

    fig, (ax1, ax2) = plt.subplots(2, 1, figsize=(12, 7), sharex=True,
                                    gridspec_kw={"height_ratios": [2, 1]})

    ax1.fill_between(df["month"], df["applications"], alpha=0.15, color=ACCENT)
    ax1.plot(df["month"], df["applications"], color=ACCENT, lw=1.5,
             label="Monthly Applications")
    ax1.plot(df["month"], df["rolling"], color=AMBER, lw=2.5, linestyle="--",
             label="3-month Rolling Avg")
    ax1.set_ylabel("Applications")
    ax1.legend(framealpha=0.1)
    ax1.grid(axis="y", linestyle="--")
    ax1.spines[:].set_visible(False)
    ax1.set_title("Application Volume & Offer Rate Over Time",
                  fontsize=14, fontweight="bold", color="white", pad=14)

    ax2.bar(df["month"], df["offer_rate"], color=GREEN, alpha=0.7, width=0.6)
    ax2.set_ylabel("Offer Rate %")
    ax2.set_xlabel("Month")
    ax2.grid(axis="y", linestyle="--")
    ax2.spines[:].set_visible(False)
    plt.xticks(rotation=45, ha="right", fontsize=8)

    fig.tight_layout()
    fig.savefig(OUT_DIR / "chart_02_monthly_trend.png", dpi=150, bbox_inches="tight")
    plt.close()
    print("✓ chart_02_monthly_trend.png")


# ── Chart 3: Source channel heatmap ──────────────────────────────────────────
def chart_source_channel(con: sqlite3.Connection) -> None:
    sql = """
    SELECT
        ap.source_channel,
        j.industry,
        COUNT(*) FILTER (WHERE a.status = 'Hired') AS hires
    FROM applicants ap
    JOIN applications a ON ap.applicant_id = a.applicant_id
    JOIN jobs j ON a.job_id = j.job_id
    GROUP BY ap.source_channel, j.industry
    """
    df = pd.read_sql(sql, con)
    pivot = df.pivot_table(index="source_channel", columns="industry",
                           values="hires", aggfunc="sum", fill_value=0)

    fig, ax = plt.subplots(figsize=(13, 6))
    sns.heatmap(pivot, ax=ax, cmap="YlOrRd", linewidths=0.4, linecolor="#21262d",
                annot=True, fmt="d", annot_kws={"size": 9},
                cbar_kws={"label": "Hires"})
    ax.set_title("Hires by Source Channel × Industry",
                 fontsize=14, fontweight="bold", color="white", pad=14)
    ax.set_xlabel("")
    ax.set_ylabel("")
    plt.xticks(rotation=45, ha="right")
    fig.tight_layout()
    fig.savefig(OUT_DIR / "chart_03_source_heatmap.png", dpi=150, bbox_inches="tight")
    plt.close()
    print("✓ chart_03_source_heatmap.png")


# ── Chart 4: Salary distribution by role ─────────────────────────────────────
def chart_salary_dist(con: sqlite3.Connection) -> None:
    sql = """
    SELECT j.title, o.offered_salary
    FROM offers o
    JOIN applications a ON o.application_id = a.application_id
    JOIN jobs j ON a.job_id = j.job_id
    WHERE o.accepted = 1
    """
    df = pd.read_sql(sql, con)
    order = df.groupby("title")["offered_salary"].median().sort_values(ascending=False).index

    fig, ax = plt.subplots(figsize=(12, 6))
    bp = ax.boxplot(
        [df[df["title"] == t]["offered_salary"].values / 1000 for t in order],
        labels=order,
        patch_artist=True,
        medianprops={"color": AMBER, "linewidth": 2},
        whiskerprops={"color": "#8b949e"},
        capprops={"color": "#8b949e"},
        flierprops={"marker": ".", "color": ACCENT, "alpha": 0.5},
    )
    for patch, color in zip(bp["boxes"], PALETTE * 3):
        patch.set_facecolor(color)
        patch.set_alpha(0.35)

    ax.yaxis.set_major_formatter(mticker.FuncFormatter(lambda x, _: f"${x:.0f}K"))
    ax.set_xlabel("Role")
    ax.set_ylabel("Accepted Offer Salary (AUD)")
    ax.set_title("Accepted Salary Distribution by Role",
                 fontsize=14, fontweight="bold", color="white", pad=14)
    ax.grid(axis="y", linestyle="--")
    ax.spines[:].set_visible(False)
    plt.xticks(rotation=30, ha="right")
    fig.tight_layout()
    fig.savefig(OUT_DIR / "chart_04_salary_dist.png", dpi=150, bbox_inches="tight")
    plt.close()
    print("✓ chart_04_salary_dist.png")


# ── Chart 5: Interview drop-off waterfall ────────────────────────────────────
def chart_stage_dropoff(con: sqlite3.Connection) -> None:
    sql = """
    SELECT stage_name,
           COUNT(*) AS entered,
           SUM(passed) AS passed
    FROM interview_stages
    GROUP BY stage_name
    """
    df = pd.read_sql(sql, con)
    stage_order = ["Phone Screen", "Technical Test", "First Interview",
                   "Second Interview", "Final Round", "Reference Check"]
    df["stage_name"] = pd.Categorical(df["stage_name"], categories=stage_order, ordered=True)
    df = df.sort_values("stage_name").dropna()
    df["failed"] = df["entered"] - df["passed"]
    df["fail_rate"] = df["failed"] / df["entered"] * 100

    fig, ax = plt.subplots(figsize=(10, 5))
    x = range(len(df))
    ax.bar(x, df["passed"], label="Passed", color=GREEN, alpha=0.8, width=0.5)
    ax.bar(x, df["failed"], bottom=df["passed"], label="Failed/Dropped",
           color=PINK, alpha=0.8, width=0.5)

    for i, row in df.reset_index().iterrows():
        ax.text(i, row["entered"] + 1, f'{row["fail_rate"]:.0f}% fail',
                ha="center", va="bottom", fontsize=8.5, color="#c9d1d9")

    ax.set_xticks(list(x))
    ax.set_xticklabels(df["stage_name"], rotation=20, ha="right")
    ax.set_ylabel("Candidates")
    ax.set_title("Interview Stage Drop-off Analysis",
                 fontsize=14, fontweight="bold", color="white", pad=14)
    ax.legend(framealpha=0.15)
    ax.grid(axis="y", linestyle="--")
    ax.spines[:].set_visible(False)
    fig.tight_layout()
    fig.savefig(OUT_DIR / "chart_05_stage_dropoff.png", dpi=150, bbox_inches="tight")
    plt.close()
    print("✓ chart_05_stage_dropoff.png")


def main() -> None:
    con = get_con()
    chart_funnel(con)
    chart_monthly_trend(con)
    chart_source_channel(con)
    chart_salary_dist(con)
    chart_stage_dropoff(con)
    con.close()
    print(f"\n✓ All charts saved to {OUT_DIR}/")


if __name__ == "__main__":
    main()
