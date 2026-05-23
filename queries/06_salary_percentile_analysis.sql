-- ============================================================
-- Query 06: Salary Band & Negotiation Percentile Analysis
-- Technique: NTILE · PERCENTILE_CONT (via window) · CASE branching
-- Business Q: What % of candidates negotiate up, and by how much?
-- ============================================================

WITH offer_details AS (
    SELECT
        o.offer_id,
        o.offered_salary,
        o.target_salary,
        o.accepted,
        o.negotiated,
        o.offered_salary - o.target_salary                AS delta,           -- positive = overpaid vs expectation
        j.title,
        j.industry,
        j.city
    FROM offers o
    JOIN applications a ON o.application_id = a.application_id
    JOIN jobs j          ON a.job_id          = j.job_id
),
with_bands AS (
    SELECT
        *,
        NTILE(10) OVER (ORDER BY offered_salary)           AS salary_decile,
        AVG(offered_salary) OVER (PARTITION BY industry)   AS industry_avg_offer,
        AVG(offered_salary) OVER (PARTITION BY title)      AS role_avg_offer,
        MAX(offered_salary) OVER (PARTITION BY industry)   AS industry_max_offer,
        MIN(offered_salary) OVER (PARTITION BY industry)   AS industry_min_offer
    FROM offer_details
)
SELECT
    industry,
    title,
    COUNT(*)                                               AS total_offers,
    ROUND(AVG(offered_salary))                             AS avg_offered,
    ROUND(AVG(target_salary))                              AS avg_expected,
    ROUND(AVG(delta))                                      AS avg_delta,
    ROUND(AVG(industry_avg_offer))                         AS industry_avg,
    COUNT(*) FILTER (WHERE negotiated = 1)                 AS negotiated_count,
    ROUND(COUNT(*) FILTER (WHERE negotiated = 1) * 100.0 / COUNT(*), 1) AS negotiation_rate_pct,
    COUNT(*) FILTER (WHERE accepted = 1)                   AS accepted_count,
    ROUND(COUNT(*) FILTER (WHERE accepted = 1) * 100.0 / COUNT(*), 1)   AS acceptance_rate_pct,
    -- acceptance rate when candidate negotiated vs not
    ROUND(COUNT(*) FILTER (WHERE negotiated = 1 AND accepted = 1) * 100.0
          / NULLIF(COUNT(*) FILTER (WHERE negotiated = 1), 0), 1)        AS accept_rate_if_negotiated,
    ROUND(COUNT(*) FILTER (WHERE negotiated = 0 AND accepted = 1) * 100.0
          / NULLIF(COUNT(*) FILTER (WHERE negotiated = 0), 0), 1)        AS accept_rate_if_not_negotiated
FROM with_bands
GROUP BY industry, title
ORDER BY industry, avg_offered DESC;
