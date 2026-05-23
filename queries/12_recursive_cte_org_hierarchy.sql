-- ============================================================
-- Query 12: Recursive CTE — Multi-stage Interview Chain Tracking
-- Technique: WITH RECURSIVE · Depth tracking · Path reconstruction
-- Business Q: For each hired candidate, reconstruct the full interview
--             journey from application → hire as a path string.
-- ============================================================

-- First, materialise the stage sequence per application as a path
WITH RECURSIVE stage_path AS (
    -- Anchor: first stage for each application
    SELECT
        ist.application_id,
        ist.stage_name,
        ist.stage_date,
        ist.passed,
        1                                                  AS depth,
        ist.stage_name                                     AS path
    FROM interview_stages ist
    WHERE ist.stage_date = (
        SELECT MIN(s2.stage_date)
        FROM interview_stages s2
        WHERE s2.application_id = ist.application_id
    )

    UNION ALL

    -- Recursive: next stage
    SELECT
        ist.application_id,
        ist.stage_name,
        ist.stage_date,
        ist.passed,
        sp.depth + 1,
        sp.path || ' → ' || ist.stage_name
    FROM interview_stages ist
    JOIN stage_path sp ON ist.application_id = sp.application_id
                       AND ist.stage_date > sp.stage_date
                       AND ist.stage_date = (
                           SELECT MIN(s3.stage_date)
                           FROM interview_stages s3
                           WHERE s3.application_id = ist.application_id
                             AND s3.stage_date > sp.stage_date
                       )
    WHERE sp.depth < 10   -- guard against infinite loops
),
-- Take the longest path per application (deepest = most stages cleared)
final_paths AS (
    SELECT
        application_id,
        MAX(depth)                                         AS total_stages,
        MAX(path)                                          AS interview_journey   -- longest path string
    FROM stage_path
    GROUP BY application_id
)
SELECT
    a.application_id,
    ap.name,
    j.title                                                AS role,
    j.industry,
    j.city,
    ap.years_exp,
    ap.primary_skill,
    fp.total_stages,
    fp.interview_journey,
    a.days_to_close                                        AS days_to_hire
FROM final_paths fp
JOIN applications a  ON fp.application_id = a.application_id
JOIN applicants ap   ON a.applicant_id    = ap.applicant_id
JOIN jobs j          ON a.job_id          = j.job_id
WHERE a.status = 'Hired'
ORDER BY fp.total_stages DESC, a.days_to_close;
