-- ============================================================
-- Query 11: Geographic Market Analysis — Supply vs Demand by City
-- Technique: Multi-table JOIN · CROSS JOIN for market coverage ·
--            Running totals · City ranking
-- Business Q: Which cities are talent oversupplied vs understaffed?
-- ============================================================

WITH city_demand AS (
    SELECT
        city,
        COUNT(*)                                           AS open_roles,
        SUM(headcount)                                     AS total_seats,
        ROUND(AVG((salary_min + salary_max) / 2.0))       AS avg_salary_midpoint
    FROM jobs
    GROUP BY city
),
city_supply AS (
    SELECT
        city,
        COUNT(*)                                           AS total_candidates,
        ROUND(AVG(years_exp), 1)                           AS avg_experience,
        COUNT(*) FILTER (WHERE highest_degree IN ('Master','PhD'))
                                                           AS postgrad_count
    FROM applicants
    GROUP BY city
),
city_outcomes AS (
    SELECT
        ap.city,
        COUNT(*) FILTER (WHERE a.status = 'Hired')         AS hires,
        COUNT(*) FILTER (WHERE a.status IN ('Offered','Hired')) AS offers
    FROM applicants ap
    JOIN applications a ON ap.applicant_id = a.applicant_id
    GROUP BY ap.city
),
combined AS (
    SELECT
        COALESCE(d.city, s.city)                           AS city,
        COALESCE(d.open_roles, 0)                          AS open_roles,
        COALESCE(d.total_seats, 0)                         AS seats,
        COALESCE(s.total_candidates, 0)                    AS candidates,
        COALESCE(s.avg_experience, 0)                      AS avg_exp,
        COALESCE(s.postgrad_count, 0)                      AS postgrads,
        COALESCE(o.hires, 0)                               AS hires,
        d.avg_salary_midpoint
    FROM city_demand d
    FULL OUTER JOIN city_supply   s ON d.city = s.city
    LEFT JOIN city_outcomes       o ON d.city = o.city
)
SELECT
    city,
    open_roles,
    seats,
    candidates,
    hires,
    avg_exp,
    avg_salary_midpoint,
    ROUND(seats * 1.0 / NULLIF(candidates, 0), 2)         AS demand_supply_ratio,
    ROUND(hires * 100.0 / NULLIF(candidates, 0), 1)       AS hire_rate_pct,
    -- running total of seats across cities (ranked by demand)
    SUM(seats) OVER (ORDER BY seats DESC
                     ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
                                                           AS cumulative_seats,
    CASE
        WHEN seats * 1.0 / NULLIF(candidates, 0) > 0.3 THEN 'Talent Shortage'
        WHEN seats * 1.0 / NULLIF(candidates, 0) < 0.1 THEN 'Oversupplied'
        ELSE 'Balanced'
    END                                                    AS market_condition
FROM combined
ORDER BY demand_supply_ratio DESC;
