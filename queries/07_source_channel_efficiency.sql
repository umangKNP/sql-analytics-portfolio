-- ============================================================
-- Query 07: Recruitment Channel Efficiency (Source ROI)
-- Technique: Multi-level aggregation · Ratio chains · CASE tiers
-- Business Q: Which channels produce the best hire rate per application?
-- ============================================================

WITH channel_funnel AS (
    SELECT
        ap.source_channel,
        COUNT(DISTINCT ap.applicant_id)                    AS unique_candidates,
        COUNT(a.application_id)                            AS applications,
        COUNT(a.application_id) FILTER (WHERE a.status IN ('Progressed','Offered','Hired'))
                                                           AS reached_interview,
        COUNT(a.application_id) FILTER (WHERE a.status IN ('Offered','Hired'))
                                                           AS offers,
        COUNT(a.application_id) FILTER (WHERE a.status = 'Hired')
                                                           AS hires,
        ROUND(AVG(ap.years_exp), 1)                        AS avg_candidate_exp
    FROM applicants ap
    JOIN applications a ON ap.applicant_id = a.applicant_id
    GROUP BY ap.source_channel
),
with_rates AS (
    SELECT
        source_channel,
        unique_candidates,
        applications,
        reached_interview,
        offers,
        hires,
        avg_candidate_exp,
        ROUND(reached_interview * 100.0 / NULLIF(applications, 0), 1)  AS interview_rate_pct,
        ROUND(offers * 100.0 / NULLIF(applications, 0), 1)             AS offer_rate_pct,
        ROUND(hires * 100.0 / NULLIF(applications, 0), 1)              AS hire_rate_pct,
        ROUND(hires * 100.0 / NULLIF(offers, 0), 1)                    AS offer_to_hire_pct,
        -- rank channels by hire rate
        RANK() OVER (ORDER BY hires * 100.0 / NULLIF(applications, 0) DESC) AS hire_rate_rank
    FROM channel_funnel
)
SELECT
    hire_rate_rank                                         AS rank,
    source_channel,
    applications,
    offers,
    hires,
    interview_rate_pct,
    offer_rate_pct,
    hire_rate_pct,
    avg_candidate_exp,
    CASE
        WHEN hire_rate_pct >= 10 THEN 'High Performer'
        WHEN hire_rate_pct >= 5  THEN 'Average'
        ELSE 'Under Performer'
    END                                                    AS channel_tier
FROM with_rates
ORDER BY hire_rate_rank;
