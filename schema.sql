CREATE TABLE IF NOT EXISTS links (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  url         TEXT NOT NULL UNIQUE,
  title       TEXT,
  description TEXT,
  image       TEXT,
  created_at  INTEGER NOT NULL DEFAULT (unixepoch()),
  read_at     INTEGER,                      -- NULL = unread
  favorite    INTEGER NOT NULL DEFAULT 0,
  msg_id      INTEGER                       -- message in the bot chat
);
