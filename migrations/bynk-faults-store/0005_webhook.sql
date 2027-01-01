-- When the current opening of the fault began. With the fault's id it names a webhook, so
-- that a receiver can tell a repeat from a fault that returned. Not known for a fault
-- last opened before this.
ALTER TABLE faults ADD COLUMN opened INTEGER;

-- 0 until the webhook has been sent for this opening of the fault. 1 for the faults that
-- are already here, so that a new webhook doesn't start with all of them.
ALTER TABLE faults ADD COLUMN hooked INTEGER NOT NULL DEFAULT 1 CHECK (hooked IN (0, 1));

-- Finds the faults that wait for a webhook.
CREATE INDEX faults_unhooked ON faults (hooked, open);

-- One row: until when no run may send webhooks, because one is sending them now, or the
-- last one failed.
CREATE TABLE hook (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  heldUntil INTEGER
);
INSERT INTO hook (id, heldUntil) VALUES (1, NULL);
