-- ============================================================
-- Query 08: Time-to-Hire Distribution by Industry & Role
-- Technique: LEAD/LAG · Date arithmetic · Distribution buckets
-- Business Q: How long do roles take to fill, and where are the
--             bottlenecks in the interview pipeline?
-- ============================================================

WITH hire_timelines AS (
    SELECT
        a.application_id,
        a.applicant_id,
        j.title,
        j.industry,
        j.city,
        a.applied_date,
        a.days_to_close,
        -- days at each interview stage
        ist.stage_name,
        ist.stage_date,
        LAG(ist.stage_date) OVER (
            PARTITION BY a.application_id
            ORDER BY ist.stage_date
        )                                                  AS prev_stage_date,
        JULIANDAY(ist.stage_date) -
        JULIANDAY(LAG(ist.stage_date) OVER (
            PARTITION BY a.application_id
            ORDER BY ist.stage_date
        ))                                                 AS days_between_stages
    FROM applications a
    JOIN jobs j ON a.job_id = j.job_id
    LEFT JOIN interview_stages ist ON a.application_id = ist.application_id
    WHERE a.status IN ('Offered', 'Hired')
      AND a.days_to_close IS NOT NULL
),
stage_bottlenecks AS (
    SELECT
        stage_name,
        COUNT(*)                                           AS occurrences,
        ROUND(AVG(days_between_stages), 1)                 AS avg_days_waiting,
        ROUND(MAX(days_between_stages), 0)                 AS max_days_waiting
    FROM hire_timelines
    WHERE prev_stage_date IS NOT NULL
    GROUP BY stage_name
),
role_summary AS (
    SELECT
        title,
        industry,
        COUNT(DISTINCT application_id)                     AS hires,
        ROUND(AVG(days_to_close), 0)                       AS avg_days_to_hire,
        MIN(days_to_close)                                 AS min_days,
        MAX(days_to_close)                                 AS max_days,
        COUNT(*) FILTER (WHERE days_to_close <= 14)        AS hired_lt_2wks,
        COUNT(*) FILTER (WHERE days_to_close BETWEEN 15 AND 30) AS hired_2_4wks,
        COUNT(*) FILTER (WHERE days_to_close BETWEEN 31 AND 60) AS hired_4_8wks,
        COUNT(*) FILTER (WHERE days_to_close > 60)         AS hired_gt_8wks
    FROM hire_timelines
    GROUP BY title, industry
)
SELECT * FROM role_summary
ORDER BY avg_days_to_hire DESC;
