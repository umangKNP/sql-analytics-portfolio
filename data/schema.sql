-- ============================================================
-- recruitment.db  ·  Schema Definition
-- Australian Recruitment Analytics Dataset
-- ============================================================

CREATE TABLE applicants (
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

CREATE TABLE jobs (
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

CREATE TABLE applications (
    application_id  INTEGER PRIMARY KEY,
    applicant_id    INTEGER NOT NULL REFERENCES applicants(applicant_id),
    job_id          INTEGER NOT NULL REFERENCES jobs(job_id),
    applied_date    DATE    NOT NULL,
    status          TEXT    NOT NULL,   -- Rejected | Progressed | Withdrawn | Offered | Hired
    rejection_stage TEXT,               -- which stage they were rejected at
    days_to_close   INTEGER             -- NULL unless Offered/Hired
);

CREATE TABLE interview_stages (
    stage_id        INTEGER PRIMARY KEY,
    application_id  INTEGER NOT NULL REFERENCES applications(application_id),
    stage_name      TEXT    NOT NULL,
    stage_date      DATE    NOT NULL,
    passed          INTEGER NOT NULL,   -- 0 | 1
    interviewer_id  INTEGER,
    notes           TEXT
);

CREATE TABLE offers (
    offer_id        INTEGER PRIMARY KEY,
    application_id  INTEGER NOT NULL REFERENCES applications(application_id),
    offered_salary  INTEGER NOT NULL,
    target_salary   INTEGER NOT NULL,
    offer_date      DATE    NOT NULL,
    response_date   DATE,
    accepted        INTEGER NOT NULL,   -- 0 | 1
    negotiated      INTEGER NOT NULL    -- 0 | 1
);
