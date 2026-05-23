-- ============================================================
-- Query 03: Applicant Ranking by Interview Performance
-- Technique: Window functions · ROW_NUMBER · RANK · DENSE_RANK
--            NTILE · PERCENT_RANK
-- Business Q: Rank candidates within their applied industry by
--             interview pass rate and experience tier.
-- ============================================================

WITH candidate_stats AS (
    SELECT
        ap.applicant_id,
        ap.name,
        ap.years_exp,
        ap.city,
        ap.primary_skill,
        j.industry,
        COUNT(DISTINCT a.application_id)                  AS total_applications,
        COUNT(DISTINCT ist.stage_id)                      AS total_stages,
        SUM(ist.passed)                                   AS stages_passed,
        COUNT(*) FILTER (WHERE a.status = 'Hired')        AS times_hired
    FROM applicants ap
    JOIN applications a   ON ap.applicant_id  = a.applicant_id
    JOIN jobs j           ON a.job_id          = j.job_id
    LEFT JOIN interview_stages ist ON a.application_id = ist.application_id
    GROUP BY ap.applicant_id, ap.name, ap.years_exp, ap.city, ap.primary_skill, j.industry
),
ranked AS (
    SELECT
        *,
        ROUND(stages_passed * 100.0 / NULLIF(total_stages, 0), 1) AS pass_rate_pct,
        ROW_NUMBER()  OVER (PARTITION BY industry ORDER BY stages_passed DESC)  AS rn_by_industry,
        RANK()        OVER (PARTITION BY industry ORDER BY stages_passed DESC)  AS rank_by_industry,
        DENSE_RANK()  OVER (PARTITION BY industry ORDER BY years_exp DESC)      AS exp_rank,
        NTILE(4)      OVER (PARTITION BY industry ORDER BY stages_passed DESC)  AS quartile,
        ROUND(PERCENT_RANK()
              OVER (PARTITION BY industry ORDER BY stages_passed), 2)           AS pct_rank
    FROM candidate_stats
    WHERE total_stages > 0
)
SELECT
    industry,
    name,
    years_exp,
    primary_skill,
    pass_rate_pct,
    rank_by_industry,
    CASE quartile
        WHEN 1 THEN 'Top 25%'
        WHEN 2 THEN 'Upper-mid'
        WHEN 3 THEN 'Lower-mid'
        WHEN 4 THEN 'Bottom 25%'
    END                                                   AS performance_tier
FROM ranked
WHERE rank_by_industry <= 5
ORDER BY industry, rank_by_industry;
