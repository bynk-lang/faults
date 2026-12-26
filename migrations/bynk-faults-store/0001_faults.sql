-- One row per fault: the same kind of error, at the same place, in the same
-- handler of the same Worker. The line is not part of what makes a fault the
-- same one, because an edit above it moves it.
CREATE TABLE faults (
  id INTEGER PRIMARY KEY,
  worker TEXT NOT NULL,
  -- '' where the fault's log line did not name them.
  context TEXT NOT NULL,
  handler TEXT NOT NULL,
  kind TEXT NOT NULL,
  -- The first frame in a `.bynk` file; '' where there is none.
  file TEXT NOT NULL,
  fn TEXT NOT NULL,
  line INTEGER,
  -- From the latest sighting. Both can hold personal data.
  message TEXT NOT NULL,
  stack TEXT NOT NULL,
  version TEXT,
  sightings INTEGER NOT NULL,
  firstSeen INTEGER NOT NULL,
  lastSeen INTEGER NOT NULL,
  -- When it was last marked fixed. A later sighting sets `open` again and
  -- leaves this, so the page can say the fault returned.
  fixedAt INTEGER,
  open INTEGER NOT NULL CHECK (open IN (0, 1)),
  -- 0 until an email has been sent for this opening of the fault.
  told INTEGER NOT NULL CHECK (told IN (0, 1)),
  UNIQUE (worker, context, handler, kind, file, fn)
);

CREATE INDEX faults_by_last_seen ON faults (open, lastSeen);
