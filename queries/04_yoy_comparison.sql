-- ============================================================
-- Query 04: Year-over-Year Application Volume & Offer Rate
-- Technique: LAG window function · YoY delta · NULLIF guard
-- Business Q: Is hiring activity growing or shrinking?
-- ============================================================

WITH monthly AS (
    SELECT
        STRFTIME('%Y', applied_date)                       AS yr,
        STRFTIME('%m', applied_date)                       AS mo,
        STRFTIME('%Y-%m', applied_date)                    AS period,
        COUNT(*)                                           AS applications,
        COUNT(*) FILTER (WHERE status IN ('Offered','Hired')) AS offers,
        COUNT(*) FILTER (WHERE status = 'Hired')           AS hires
    FROM applications
    GROUP BY yr, mo
),
yoy AS (
    SELECT
        period, yr, mo,
        applications, offers, hires,
        LAG(applications) OVER (PARTITION BY mo ORDER BY yr) AS prev_yr_applications,
        LAG(offers)       OVER (PARTITION BY mo ORDER BY yr) AS prev_yr_offers,
        LAG(hires)        OVER (PARTITION BY mo ORDER BY yr) AS prev_yr_hires
    FROM monthly
)
SELECT
    period,
    applications,
    offers,
    hires,
    ROUND(offers * 100.0 / NULLIF(applications, 0), 1)    AS offer_rate_pct,
    prev_yr_applications,
    CASE
        WHEN prev_yr_applications IS NULL THEN NULL
        ELSE ROUND((applications - prev_yr_applications) * 100.0
                   / NULLIF(prev_yr_applications, 0), 1)
    END                                                    AS apps_yoy_delta_pct,
    CASE
        WHEN prev_yr_offers IS NULL THEN NULL
        ELSE ROUND((offers - prev_yr_offers) * 100.0
                   / NULLIF(prev_yr_offers, 0), 1)
    END                                                    AS offers_yoy_delta_pct
FROM yoy
ORDER BY period;
