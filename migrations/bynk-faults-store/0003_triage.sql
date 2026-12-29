-- The version that first showed the fault. Not known for a fault from before this.
ALTER TABLE faults ADD COLUMN firstVersion TEXT;

-- 1 for a fault that is counted and otherwise left alone: it is never open.
ALTER TABLE faults ADD COLUMN ignored INTEGER NOT NULL DEFAULT 0 CHECK (ignored IN (0, 1));

-- The version a fault was still in when it was marked as fixed in the next one.
-- A sighting from that version does not open it again.
ALTER TABLE faults ADD COLUMN fixedVersion TEXT;

-- The latest 20 sightings of each fault: a new one takes the slot of the oldest.
CREATE TABLE sightings (
  fault INTEGER NOT NULL,
  slot INTEGER NOT NULL,
  at INTEGER NOT NULL,
  version TEXT,
  trace TEXT,
  PRIMARY KEY (fault, slot)
);
