-- Every scheduled job that has run, learned from its runs. A schedule is known by its
-- text alone, as Cloudflare reports it.
CREATE TABLE jobs (
  worker TEXT NOT NULL,
  cron TEXT NOT NULL,
  -- When its latest run was due, not when it started.
  ranAt INTEGER NOT NULL,
  -- When the next one is due. NULL for a schedule that could not be read.
  due INTEGER,
  version TEXT,
  -- 1 once a fault has been noted for this silence. Its next run sets it back to 0.
  missed INTEGER NOT NULL DEFAULT 0 CHECK (missed IN (0, 1)),
  PRIMARY KEY (worker, cron)
);

CREATE INDEX jobs_by_due ON jobs (missed, due);
