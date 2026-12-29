-- The trace id Bynk logged beside the latest sighting, to find its log lines by.
ALTER TABLE faults ADD COLUMN trace TEXT;

-- Finds the faults that wait for an email.
CREATE INDEX faults_untold ON faults (told, open);

-- Every Worker that sends its runs here, and when it was last heard from. A
-- name in this table is how a page with no faults shows that it is working.
CREATE TABLE workers (
  name TEXT PRIMARY KEY,
  version TEXT,
  firstHeard INTEGER NOT NULL,
  lastHeard INTEGER NOT NULL
);

-- One row: when an alert email was last tried. Alerts within five minutes of
-- it wait, and go together.
CREATE TABLE postbox (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  triedAt INTEGER
);
INSERT INTO postbox (id, triedAt) VALUES (1, NULL);

-- What went wrong in Bynk Faults itself: 'store' or 'email'.
CREATE TABLE troubles (
  kind TEXT PRIMARY KEY,
  detail TEXT NOT NULL,
  times INTEGER NOT NULL,
  latest INTEGER NOT NULL
);
