"""
Generate a realistic Australian recruitment analytics dataset.
Creates 5 normalised tables in SQLite: applicants, jobs, applications,
interview_stages, and offers.
"""
import sqlite3
import random
import os
from datetime import date, timedelta
from faker import Faker

fake = Faker("en_AU")
random.seed(42)

DB_PATH = os.path.join(os.path.dirname(__file__), "recruitment.db")

# ── Lookup tables ──────────────────────────────────────────────────────────────
INDUSTRIES   = ["Technology", "Finance", "Healthcare", "Government", "Education",
                 "Logistics", "Retail", "Consulting", "Energy", "Manufacturing"]
ROLES        = ["Data Analyst", "BI Developer", "Data Engineer", "Analytics Manager",
                 "SQL Developer", "Reporting Analyst", "Business Analyst",
                 "Product Analyst", "Data Science Analyst", "Insights Analyst"]
SOURCES      = ["LinkedIn", "SEEK", "Indeed", "Referral", "Company Website",
                 "Recruiter Outreach", "Glassdoor", "University Board"]
SKILLS       = ["SQL", "Python", "Power BI", "Tableau", "Excel", "R",
                 "Azure", "AWS", "Databricks", "DAX", "ETL", "Spark",
                 "Statistical Analysis", "Data Modelling", "Stakeholder Management",
                 "Power Query", "dbt", "Looker", "Alteryx", "SSIS"]
CITIES       = ["Sydney", "Melbourne", "Brisbane", "Perth", "Adelaide",
                 "Canberra", "Hobart", "Darwin"]
STAGES       = ["Phone Screen", "Technical Test", "First Interview",
                 "Second Interview", "Final Round", "Reference Check"]
WORK_TYPES   = ["Full-time", "Full-time", "Full-time", "Contract", "Part-time"]

SALARY_BANDS = {
    "Data Analyst":        (75_000,  110_000),
    "BI Developer":        (85_000,  120_000),
    "Data Engineer":       (95_000,  140_000),
    "Analytics Manager":   (120_000, 165_000),
    "SQL Developer":       (80_000,  115_000),
    "Reporting Analyst":   (70_000,  100_000),
    "Business Analyst":    (85_000,  120_000),
    "Product Analyst":     (90_000,  125_000),
    "Data Science Analyst":(95_000,  135_000),
    "Insights Analyst":    (80_000,  115_000),
}


def random_date(start: date, end: date) -> date:
    return start + timedelta(days=random.randint(0, (end - start).days))


def build_schema(cur: sqlite3.Cursor) -> None:
    cur.executescript("""
    PRAGMA journal_mode=WAL;

    CREATE TABLE IF NOT EXISTS applicants (
        applicant_id    INTEGER PRIMARY KEY,
        name            TEXT    NOT NULL,
        email           TEXT    UNIQUE NOT NULL,
        city            TEXT    NOT NULL,
        years_exp       INTEGER NOT NULL,
        highest_degree  TEXT    NOT NULL,
        primary_skill   TEXT    NOT NULL,
        secondary_skill TEXT,
        source_channel  TEXT    NOT NULL,
        created_at      DATE    NOT NULL
    );

    CREATE TABLE IF NOT EXISTS jobs (
        job_id          INTEGER PRIMARY KEY,
        title           TEXT    NOT NULL,
        industry        TEXT    NOT NULL,
        company         TEXT    NOT NULL,
        city            TEXT    NOT NULL,
        work_type       TEXT    NOT NULL,
        salary_min      INTEGER NOT NULL,
        salary_max      INTEGER NOT NULL,
        posted_date     DATE    NOT NULL,
        closed_date     DATE,
        required_skills TEXT    NOT NULL,
        headcount       INTEGER NOT NULL DEFAULT 1
    );

    CREATE TABLE IF NOT EXISTS applications (
        application_id  INTEGER PRIMARY KEY,
        applicant_id    INTEGER NOT NULL REFERENCES applicants(applicant_id),
        job_id          INTEGER NOT NULL REFERENCES jobs(job_id),
        applied_date    DATE    NOT NULL,
        status          TEXT    NOT NULL,   -- Rejected/Progressed/Withdrawn/Offered/Hired
        rejection_stage TEXT,
        days_to_close   INTEGER
    );

    CREATE TABLE IF NOT EXISTS interview_stages (
        stage_id        INTEGER PRIMARY KEY,
        application_id  INTEGER NOT NULL REFERENCES applications(application_id),
        stage_name      TEXT    NOT NULL,
        stage_date      DATE    NOT NULL,
        passed          INTEGER NOT NULL,  -- 0/1
        interviewer_id  INTEGER,
        notes           TEXT
    );

    CREATE TABLE IF NOT EXISTS offers (
        offer_id        INTEGER PRIMARY KEY,
        application_id  INTEGER NOT NULL REFERENCES applications(application_id),
        offered_salary  INTEGER NOT NULL,
        target_salary   INTEGER NOT NULL,
        offer_date      DATE    NOT NULL,
        response_date   DATE,
        accepted        INTEGER NOT NULL,  -- 0/1
        negotiated      INTEGER NOT NULL   -- 0/1
    );
    """)


def seed_applicants(cur: sqlite3.Cursor, n: int = 600) -> list[int]:
    degrees = ["Bachelor", "Bachelor", "Master", "Master", "PhD", "Diploma"]
    rows = []
    for i in range(1, n + 1):
        skills_sample = random.sample(SKILLS, 2)
        rows.append((
            i, fake.name(), f"applicant{i}@{fake.domain_name()}",
            random.choice(CITIES),
            random.randint(1, 12),
            random.choice(degrees),
            skills_sample[0], skills_sample[1],
            random.choice(SOURCES),
            random_date(date(2023, 1, 1), date(2024, 6, 30)).isoformat(),
        ))
    cur.executemany(
        "INSERT INTO applicants VALUES (?,?,?,?,?,?,?,?,?,?)", rows
    )
    return [r[0] for r in rows]


def seed_jobs(cur: sqlite3.Cursor, n: int = 120) -> list[int]:
    rows = []
    for i in range(1, n + 1):
        role  = random.choice(ROLES)
        lo, hi = SALARY_BANDS[role]
        band_lo = random.randint(lo, hi - 10_000)
        band_hi = band_lo + random.randint(10_000, 30_000)
        posted  = random_date(date(2023, 1, 1), date(2024, 3, 31))
        closed  = posted + timedelta(days=random.randint(14, 90)) if random.random() > 0.15 else None
        req_skills = ", ".join(random.sample(SKILLS, random.randint(3, 6)))
        rows.append((
            i, role,
            random.choice(INDUSTRIES),
            fake.company(),
            random.choice(CITIES),
            random.choice(WORK_TYPES),
            band_lo, band_hi,
            posted.isoformat(),
            closed.isoformat() if closed else None,
            req_skills,
            random.randint(1, 3),
        ))
    cur.executemany(
        "INSERT INTO jobs VALUES (?,?,?,?,?,?,?,?,?,?,?,?)", rows
    )
    return [r[0] for r in rows]


def seed_applications(
    cur: sqlite3.Cursor,
    applicant_ids: list[int],
    job_ids: list[int],
    n: int = 1_500,
) -> list[int]:
    statuses = ["Rejected", "Rejected", "Rejected", "Progressed",
                "Withdrawn", "Offered", "Hired"]
    rej_stages = STAGES + [None, None]
    rows = []
    seen = set()
    app_id = 1
    while len(rows) < n:
        aid = random.choice(applicant_ids)
        jid = random.choice(job_ids)
        if (aid, jid) in seen:
            continue
        seen.add((aid, jid))
        status = random.choice(statuses)
        applied = random_date(date(2023, 2, 1), date(2024, 6, 1))
        rej_stage = random.choice(rej_stages) if status == "Rejected" else None
        days = random.randint(5, 60) if status in ("Offered", "Hired") else None
        rows.append((app_id, aid, jid, applied.isoformat(), status, rej_stage, days))
        app_id += 1
    cur.executemany(
        "INSERT INTO applications VALUES (?,?,?,?,?,?,?)", rows
    )
    return [r[0] for r in rows]


def seed_interviews(
    cur: sqlite3.Cursor,
    application_ids: list[int],
    n_per_app: int = 2,
) -> None:
    rows = []
    stage_id = 1
    # Only progressed/offered/hired applications have interview records
    cur.execute(
        "SELECT application_id, applied_date FROM applications "
        "WHERE status IN ('Progressed','Offered','Hired')"
    )
    progressed = cur.fetchall()
    for app_id, applied_date in progressed:
        base = date.fromisoformat(applied_date)
        stages_used = random.sample(STAGES, random.randint(1, 4))
        for i, stage in enumerate(stages_used):
            stage_date = base + timedelta(days=random.randint(5 + i * 7, 12 + i * 7))
            passed = 1 if i < len(stages_used) - 1 or random.random() > 0.4 else 0
            rows.append((
                stage_id, app_id, stage,
                stage_date.isoformat(),
                passed,
                random.randint(100, 999),
                None,
            ))
            stage_id += 1
    cur.executemany(
        "INSERT INTO interview_stages VALUES (?,?,?,?,?,?,?)", rows
    )


def seed_offers(cur: sqlite3.Cursor) -> None:
    cur.execute(
        "SELECT a.application_id, a.applied_date, j.salary_min, j.salary_max "
        "FROM applications a JOIN jobs j ON a.job_id = j.job_id "
        "WHERE a.status IN ('Offered','Hired')"
    )
    rows_in = cur.fetchall()
    rows = []
    for offer_id, (app_id, applied_date, sal_min, sal_max) in enumerate(rows_in, 1):
        offered   = random.randint(sal_min, sal_max)
        target    = offered + random.randint(-5_000, 15_000)
        offer_dt  = date.fromisoformat(applied_date) + timedelta(days=random.randint(14, 45))
        accepted  = 1 if random.random() > 0.25 else 0
        negotiated = 1 if accepted and random.random() > 0.5 else 0
        response_dt = offer_dt + timedelta(days=random.randint(1, 7))
        rows.append((
            offer_id, app_id, offered, target,
            offer_dt.isoformat(), response_dt.isoformat(),
            accepted, negotiated,
        ))
    cur.executemany(
        "INSERT INTO offers VALUES (?,?,?,?,?,?,?,?)", rows
    )


def main() -> None:
    if os.path.exists(DB_PATH):
        os.remove(DB_PATH)
    con = sqlite3.connect(DB_PATH)
    cur = con.cursor()
    build_schema(cur)
    print("→ Seeding applicants…")
    a_ids = seed_applicants(cur)
    print("→ Seeding jobs…")
    j_ids = seed_jobs(cur)
    print("→ Seeding applications…")
    app_ids = seed_applications(cur, a_ids, j_ids)
    print("→ Seeding interview stages…")
    seed_interviews(cur, app_ids)
    print("→ Seeding offers…")
    seed_offers(cur)
    con.commit()
    con.close()

    # Quick row-count summary
    con = sqlite3.connect(DB_PATH)
    for tbl in ["applicants", "jobs", "applications", "interview_stages", "offers"]:
        (n,) = con.execute(f"SELECT COUNT(*) FROM {tbl}").fetchone()
        print(f"   {tbl:<20} {n:>6} rows")
    con.close()
    print(f"\n✓ Database written to {DB_PATH}")


if __name__ == "__main__":
    main()
