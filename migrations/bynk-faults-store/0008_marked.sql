-- Who marked a fault as fixed or ignored, and when. The name is kept, not the person's id,
-- so that it still says who after they are removed. An empty name is
-- the access key, and NULL is one marked before this.
ALTER TABLE faults ADD COLUMN markedBy TEXT;
ALTER TABLE faults ADD COLUMN markedAt INTEGER;
