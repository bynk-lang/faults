-- The sign-in links emailed in the last hour, when SIGN_IN_BY_EMAIL is on. Each works
-- once. Only a digest is kept, so this table signs no one in.
CREATE TABLE links (
  digest TEXT PRIMARY KEY,
  sentAt INTEGER NOT NULL,
  used INTEGER NOT NULL DEFAULT 0 CHECK (used IN (0, 1))
);
