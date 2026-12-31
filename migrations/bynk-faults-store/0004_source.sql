-- The Git commit the latest sighting's version was built from, for the links to its
-- source. It ends in `-dirty` when that build had changes that were not committed.
ALTER TABLE faults ADD COLUMN builtFrom TEXT;
