-- ============================================================
-- Query 09: Skills Supply vs Demand Gap Analysis
-- Technique: String splitting simulation · Set comparison · Ratios
-- Business Q: Which skills are in high demand but low supply?
-- ============================================================

-- Skills demanded by open roles
WITH demanded AS (
    SELECT
        TRIM(value)                                        AS skill,
        COUNT(DISTINCT job_id)                             AS jobs_requiring,
        SUM(headcount)                                     AS seats_requiring
    FROM jobs,
         JSON_EACH('["' || REPLACE(required_skills, ', ', '","') || '"]')
    GROUP BY TRIM(value)
),
-- Skills held by applicants (primary only for clarity)
supplied AS (
    SELECT
        primary_skill                                      AS skill,
        COUNT(*)                                           AS candidates_with_skill
    FROM applicants
    GROUP BY primary_skill
),
-- Applicants who got hired by skill
hired_by_skill AS (
    SELECT
        ap.primary_skill                                   AS skill,
        COUNT(*)                                           AS hires
    FROM applicants ap
    JOIN applications a ON ap.applicant_id = a.applicant_id
    WHERE a.status = 'Hired'
    GROUP BY ap.primary_skill
)
SELECT
    d.skill,
    d.jobs_requiring,
    d.seats_requiring,
    COALESCE(s.candidates_with_skill, 0)                  AS candidate_supply,
    COALESCE(h.hires, 0)                                  AS actual_hires,
    ROUND(d.seats_requiring * 1.0
          / NULLIF(s.candidates_with_skill, 0), 2)        AS demand_supply_ratio,
    CASE
        WHEN d.seats_requiring * 1.0 / NULLIF(s.candidates_with_skill, 0) > 1.5
             THEN '🔴 Critical shortage'
        WHEN d.seats_requiring * 1.0 / NULLIF(s.candidates_with_skill, 0) BETWEEN 1.0 AND 1.5
             THEN '🟡 Tight market'
        ELSE '🟢 Adequate supply'
    END                                                    AS market_status
FROM demanded d
LEFT JOIN supplied s        ON d.skill = s.skill
LEFT JOIN hired_by_skill h  ON d.skill = h.skill
ORDER BY demand_supply_ratio DESC NULLS LAST;
