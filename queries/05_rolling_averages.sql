-- ============================================================
-- Query 05: 7-day & 30-day Rolling Application Volumes
-- Technique: Window frames · ROWS BETWEEN · self-join free
-- Business Q: Smooth out daily noise to see true hiring demand trend.
-- ============================================================

WITH daily AS (
    SELECT
        applied_date                                       AS day,
        COUNT(*)                                           AS daily_apps,
        COUNT(*) FILTER (WHERE status IN ('Offered','Hired')) AS daily_offers
    FROM applications
    GROUP BY applied_date
)
SELECT
    day,
    daily_apps,
    daily_offers,
    ROUND(AVG(daily_apps)
          OVER (ORDER BY day ROWS BETWEEN 6 PRECEDING AND CURRENT ROW),
          1)                                               AS rolling_7d_apps,
    ROUND(AVG(daily_apps)
          OVER (ORDER BY day ROWS BETWEEN 29 PRECEDING AND CURRENT ROW),
          1)                                               AS rolling_30d_apps,
    ROUND(SUM(daily_apps)
          OVER (ORDER BY day ROWS BETWEEN 29 PRECEDING AND CURRENT ROW),
          0)                                               AS rolling_30d_volume,
    ROUND(AVG(daily_offers * 100.0 / NULLIF(daily_apps, 0))
          OVER (ORDER BY day ROWS BETWEEN 29 PRECEDING AND CURRENT ROW),
          1)                                               AS rolling_30d_offer_rate
FROM daily
ORDER BY day;
