PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS user (
  id         TEXT PRIMARY KEY,
  email      TEXT UNIQUE,
  created_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS favorite (
  user_id    TEXT NOT NULL REFERENCES user(id) ON DELETE CASCADE,
  song_id    INTEGER NOT NULL,
  created_at INTEGER NOT NULL,
  PRIMARY KEY (user_id, song_id)
);

CREATE TABLE IF NOT EXISTS collection (
  id         TEXT PRIMARY KEY,
  owner_id   TEXT NOT NULL REFERENCES user(id) ON DELETE CASCADE,
  title      TEXT NOT NULL,
  is_public  INTEGER NOT NULL DEFAULT 0,
  share_slug TEXT UNIQUE,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS collection_item (
  collection_id TEXT NOT NULL REFERENCES collection(id) ON DELETE CASCADE,
  song_id       INTEGER NOT NULL,
  position      INTEGER NOT NULL,
  key_override  TEXT,
  PRIMARY KEY (collection_id, song_id)
);

CREATE TABLE IF NOT EXISTS submission (
  id                TEXT PRIMARY KEY,
  author_id         TEXT NOT NULL REFERENCES user(id),
  type              TEXT NOT NULL,
  payload           TEXT NOT NULL,
  status            TEXT NOT NULL DEFAULT 'pending',
  moderator_comment TEXT,
  created_at        INTEGER NOT NULL,
  updated_at        INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS submission_status_idx ON submission(status, created_at);

CREATE TABLE IF NOT EXISTS pack (
  id            TEXT PRIMARY KEY,
  kind          TEXT NOT NULL,
  version       TEXT NOT NULL,
  schema        INTEGER NOT NULL,
  manifest      TEXT NOT NULL,
  published_at  INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS audit_log (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  actor_id   TEXT,
  action     TEXT NOT NULL,
  entity     TEXT,
  entity_id  TEXT,
  created_at INTEGER NOT NULL
);
