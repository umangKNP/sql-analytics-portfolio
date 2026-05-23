# sql-analytics-portfolio

![Python](https://img.shields.io/badge/Python-3.10%2B-3776AB?logo=python&logoColor=white)
![SQLite](https://img.shields.io/badge/SQLite-3-003B57?logo=sqlite&logoColor=white)
![pandas](https://img.shields.io/badge/pandas-2.0-150458?logo=pandas&logoColor=white)
![matplotlib](https://img.shields.io/badge/matplotlib-3.7-blue)
![License](https://img.shields.io/badge/license-MIT-green)

**12 production-grade SQL queries against a realistic Australian recruitment analytics dataset.**  
Covers window functions, CTEs, cohort analysis, YoY comparisons, recursive trees, and skills gap modelling — with Python visualisations for every key insight.

---

## Dataset

A synthetic but structurally realistic recruitment database with 5 normalised tables:

```
applicants ──┐
             ├── applications ──── interview_stages
jobs ────────┘        │
                      └─────────── offers
```

| Table              | Rows   | Description                                      |
|--------------------|--------|--------------------------------------------------|
| `applicants`       | 600    | Candidate profiles, skills, source channel       |
| `jobs`             | 120    | Roles with salary bands, industry, requirements  |
| `applications`     | 1,500  | Application status pipeline                      |
| `interview_stages` | ~2,800 | Per-stage pass/fail for progressed applications  |
| `offers`           | ~350   | Salary offers, negotiation, acceptance           |

---

## Queries

| # | Query | Techniques Used |
|---|-------|-----------------|
| 01 | [Funnel Conversion](queries/01_funnel_conversion.sql) | Aggregation, FILTER, percentage calc |
| 02 | [Monthly Cohort Analysis](queries/02_cohort_retention.sql) | CTEs, STRFTIME, rolling window |
| 03 | [Candidate Ranking](queries/03_window_functions_ranking.sql) | ROW_NUMBER, RANK, DENSE_RANK, NTILE, PERCENT_RANK |
| 04 | [Year-over-Year Comparison](queries/04_yoy_comparison.sql) | LAG, NULLIF, YoY delta |
| 05 | [Rolling Averages](queries/05_rolling_averages.sql) | Window frames, ROWS BETWEEN |
| 06 | [Salary Percentile Analysis](queries/06_salary_percentile_analysis.sql) | NTILE, negotiation vs acceptance rate |
| 07 | [Source Channel Efficiency](queries/07_source_channel_efficiency.sql) | Multi-level aggregation, channel ROI ranking |
| 08 | [Time-to-Hire Distribution](queries/08_time_to_hire_analysis.sql) | LEAD/LAG, date arithmetic, bucket distribution |
| 09 | [Skills Gap Analysis](queries/09_skills_gap_analysis.sql) | String splitting, set comparison, demand/supply ratio |
| 10 | [Interview Stage Drop-off](queries/10_interview_drop_off.sql) | Waterfall CTE, FIRST_VALUE, stage sequencing |
| 11 | [Geographic Market Analysis](queries/11_geographic_concentration.sql) | FULL OUTER JOIN, running totals, market condition flags |
| 12 | [Recursive Interview Journey](queries/12_recursive_cte_org_hierarchy.sql) | WITH RECURSIVE, depth tracking, path reconstruction |

---

## Visualisations

Charts generated from query outputs via `matplotlib` + `seaborn`:

| Chart | Description |
|-------|-------------|
| `chart_01_funnel.png` | Horizontal funnel — applications → hired |
| `chart_02_monthly_trend.png` | Monthly volume + 3-month rolling avg + offer rate |
| `chart_03_source_heatmap.png` | Hires by channel × industry heatmap |
| `chart_04_salary_dist.png` | Boxplot of accepted salaries by role |
| `chart_05_stage_dropoff.png` | Interview stage pass/fail waterfall |

---

## Quick Start

```bash
# 1. Install dependencies
pip install -r requirements.txt

# 2. Generate the dataset (creates data/recruitment.db)
python data/generate_dataset.py

# 3. Run all 12 queries — results printed + exported to /outputs as CSV
python src/run_queries.py

# 4. Generate all charts (saved to /outputs as PNG)
python src/visualise.py
```

---

## Project Structure

```
sql-analytics-portfolio/
├── data/
│   ├── generate_dataset.py   # synthetic data generator (Faker + SQLite)
│   └── schema.sql            # full schema definition
├── queries/
│   ├── 01_funnel_conversion.sql
│   ├── 02_cohort_retention.sql
│   ├── ...
│   └── 12_recursive_cte_org_hierarchy.sql
├── src/
│   ├── run_queries.py        # executes all queries, exports CSV
│   └── visualise.py         # generates charts
├── outputs/                  # CSV results + PNG charts (git-ignored)
├── requirements.txt
└── README.md
```

---

## Key SQL Concepts Demonstrated

- **Window functions**: `ROW_NUMBER`, `RANK`, `DENSE_RANK`, `NTILE`, `PERCENT_RANK`, `FIRST_VALUE`, `LAG`, `LEAD`
- **Window frames**: `ROWS BETWEEN N PRECEDING AND CURRENT ROW`, `UNBOUNDED PRECEDING`
- **CTEs**: Multi-step analytical CTEs, `WITH RECURSIVE` for tree traversal
- **Aggregation**: `FILTER` clause, conditional aggregation, multi-level `GROUP BY`
- **Set operations**: `UNION ALL` for funnel materialisation
- **Date arithmetic**: `JULIANDAY`, `STRFTIME`, interval comparisons
- **Defensive coding**: `NULLIF` for division-by-zero guards, `COALESCE` for null handling
- **String operations**: `REPLACE`/`JSON_EACH` for delimited skill parsing

---

*Dataset is fully synthetic. Generated with [Faker](https://github.com/joke2k/faker) for Australian locale.*
