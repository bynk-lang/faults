-- Who may sign in by email, when ADMIN is set. `first` is the person ADMIN names, whose
-- row counts only while it still does. An id is never used again, so that a cookie of
-- someone who was removed can't become someone else's.
CREATE TABLE people (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  address TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('first', 'admin', 'member')),
  addedAt INTEGER NOT NULL
);

-- Whose link it is. One from before there were people has none, and no longer works.
ALTER TABLE links ADD COLUMN person INTEGER;

-- When each invitation of the last hour was sent, to limit them.
CREATE TABLE invitations (
  id INTEGER PRIMARY KEY,
  sentAt INTEGER NOT NULL
);
