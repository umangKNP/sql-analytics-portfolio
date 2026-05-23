-- ============================================================
-- Query 01: End-to-End Recruitment Funnel Conversion
-- Technique: Aggregation · CASE · Percentage calculation
-- Business Q: What % of applications progress through each stage?
-- ============================================================

WITH funnel AS (
    SELECT
        COUNT(*)                                                         AS total_applications,
        COUNT(*) FILTER (WHERE status != 'Withdrawn')                   AS active_pool,
        COUNT(*) FILTER (WHERE status IN ('Progressed','Offered','Hired')) AS reached_interview,
        COUNT(*) FILTER (WHERE status IN ('Offered','Hired'))            AS received_offer,
        COUNT(*) FILTER (WHERE status = 'Hired')                        AS hired
    FROM applications
)
SELECT
    'Applications Received'  AS stage,  total_applications  AS volume,
    100.0                    AS conversion_pct
FROM funnel
UNION ALL
SELECT 'Active Pool (excl. Withdrawn)',  active_pool,
    ROUND(active_pool  * 100.0 / total_applications, 1)
FROM funnel
UNION ALL
SELECT 'Reached Interview',  reached_interview,
    ROUND(reached_interview * 100.0 / total_applications, 1)
FROM funnel
UNION ALL
SELECT 'Received Offer',  received_offer,
    ROUND(received_offer  * 100.0 / total_applications, 1)
FROM funnel
UNION ALL
SELECT 'Hired',  hired,
    ROUND(hired  * 100.0 / total_applications, 1)
FROM funnel;
