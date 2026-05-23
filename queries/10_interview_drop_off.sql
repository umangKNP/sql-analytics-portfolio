-- ============================================================
-- Query 10: Interview Stage Drop-off Waterfall
-- Technique: CTEs · LEAD across stage sequence · Waterfall calc
-- Business Q: At which interview stage do we lose the most candidates?
-- ============================================================

WITH stage_order AS (
    SELECT stage_name,
           ROW_NUMBER() OVER (ORDER BY
               CASE stage_name
                   WHEN 'Phone Screen'     THEN 1
                   WHEN 'Technical Test'   THEN 2
                   WHEN 'First Interview'  THEN 3
                   WHEN 'Second Interview' THEN 4
                   WHEN 'Final Round'      THEN 5
                   WHEN 'Reference Check'  THEN 6
               END
           )                                               AS stage_seq
    FROM (SELECT DISTINCT stage_name FROM interview_stages)
),
stage_counts AS (
    SELECT
        ist.stage_name,
        so.stage_seq,
        COUNT(*)                                           AS entered_stage,
        SUM(ist.passed)                                    AS passed_stage,
        COUNT(*) - SUM(ist.passed)                        AS failed_stage
    FROM interview_stages ist
    JOIN stage_order so ON ist.stage_name = so.stage_name
    GROUP BY ist.stage_name, so.stage_seq
),
with_lead AS (
    SELECT
        *,
        LEAD(entered_stage) OVER (ORDER BY stage_seq)     AS next_stage_entrants,
        ROUND(failed_stage * 100.0 / NULLIF(entered_stage, 0), 1) AS failure_rate_pct,
        ROUND(passed_stage * 100.0 / NULLIF(entered_stage, 0), 1) AS pass_rate_pct
    FROM stage_counts
)
SELECT
    stage_seq,
    stage_name,
    entered_stage,
    passed_stage,
    failed_stage,
    failure_rate_pct,
    pass_rate_pct,
    -- pct of original pool remaining at this stage
    ROUND(entered_stage * 100.0 /
          FIRST_VALUE(entered_stage) OVER (ORDER BY stage_seq), 1) AS pct_of_original_pool
FROM with_lead
ORDER BY stage_seq;
