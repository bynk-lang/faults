-- How often each fault happened in each clock hour, for the last eight days. `hour` counts
-- from 1 January 1970.
CREATE TABLE hours (
  fault INTEGER NOT NULL,
  hour INTEGER NOT NULL,
  times INTEGER NOT NULL,
  PRIMARY KEY (fault, hour)
);

-- Finds the faults seen in an hour, and the hours to forget.
CREATE INDEX hours_by_hour ON hours (hour);

-- The latest time the fault was found to happen much more often: when that was noticed, the
-- start of the hour it was in, how often it had happened in it, and in the busiest hour
-- before it.
ALTER TABLE faults ADD COLUMN spikeAt INTEGER;
ALTER TABLE faults ADD COLUMN spikeSince INTEGER;
ALTER TABLE faults ADD COLUMN spikeTimes INTEGER;
ALTER TABLE faults ADD COLUMN spikePeak INTEGER;

-- 0 while the email or the webhook for it waits.
ALTER TABLE faults ADD COLUMN spikeTold INTEGER NOT NULL DEFAULT 1 CHECK (spikeTold IN (0, 1));
ALTER TABLE faults ADD COLUMN spikeHooked INTEGER NOT NULL DEFAULT 1 CHECK (spikeHooked IN (0, 1));

CREATE INDEX faults_spike_untold ON faults (spikeTold, open);
CREATE INDEX faults_spike_unhooked ON faults (spikeHooked, open);

-- No such alert before this time. The faults that are already here have no hours to compare
-- with yet, so theirs starts in eight days.
ALTER TABLE faults ADD COLUMN spikesFrom INTEGER NOT NULL DEFAULT 0;
UPDATE faults SET spikesFrom = (CAST(strftime('%s', 'now') AS INTEGER) + 691200) * 1000;
