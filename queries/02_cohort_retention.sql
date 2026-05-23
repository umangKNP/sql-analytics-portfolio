-- ============================================================
-- Query 02: Monthly Application Cohort → Offer Rate Over Time
-- Technique: CTEs · DATE_TRUNC equivalent · Cohort matrix
-- Business Q: Do later cohorts convert better (process improvement)?
-- ============================================================

WITH cohorts AS (
    SELECT
        applicant_id,
        application_id,
        STRFTIME('%Y-%m', applied_date)                  AS cohort_month,
        status
    FROM applications
),
cohort_totals AS (
    SELECT
        cohort_month,
        COUNT(*)                                          AS total,
        COUNT(*) FILTER (WHERE status IN ('Offered','Hired')) AS converted
    FROM cohorts
    GROUP BY cohort_month
)
SELECT
    cohort_month,
    total                                                 AS applications,
    converted                                             AS offers_or_hires,
    ROUND(converted * 100.0 / total, 1)                  AS offer_rate_pct,
    -- rolling 3-month average offer rate
    ROUND(AVG(converted * 100.0 / total)
          OVER (ORDER BY cohort_month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW),
          1)                                              AS rolling_3m_offer_rate
FROM cohort_totals
ORDER BY cohort_month;
