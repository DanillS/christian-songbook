/// Extra tables/indexes used by the app on top of the seed database.
/// Mirrors `content_cli/src/songbook_cli/build.py`; all statements are idempotent.
library;

const List<String> kUserSchema = [
  '''
  CREATE TABLE IF NOT EXISTS favorite (
    song_id    INTEGER PRIMARY KEY,
    created_at INTEGER NOT NULL
  )
  ''',
  '''
  CREATE TABLE IF NOT EXISTS collection (
    id         INTEGER PRIMARY KEY AUTOINCREMENT,
    title      TEXT NOT NULL,
    is_public  INTEGER NOT NULL DEFAULT 0,
    share_slug TEXT,
    remote_id  TEXT
  )
  ''',
  '''
  CREATE TABLE IF NOT EXISTS collection_item (
    collection_id INTEGER NOT NULL REFERENCES collection(id) ON DELETE CASCADE,
    song_id       INTEGER NOT NULL,
    position      INTEGER NOT NULL,
    key_override  TEXT,
    PRIMARY KEY (collection_id, song_id)
  )
  ''',
  '''
  CREATE TABLE IF NOT EXISTS note (
    song_id    INTEGER PRIMARY KEY,
    text       TEXT NOT NULL,
    updated_at INTEGER NOT NULL
  )
  ''',
  '''
  CREATE TABLE IF NOT EXISTS submission (
    id                INTEGER PRIMARY KEY AUTOINCREMENT,
    type              TEXT NOT NULL,
    payload           TEXT NOT NULL,
    status            TEXT NOT NULL DEFAULT 'draft',
    moderator_comment TEXT,
    remote_id         TEXT,
    created_at        INTEGER NOT NULL,
    updated_at        INTEGER NOT NULL
  )
  ''',
  'CREATE INDEX IF NOT EXISTS song_tag_song_idx ON song_tag(song_id)',
  'CREATE INDEX IF NOT EXISTS stanza_song_idx ON stanza(song_id, position)',
  'CREATE UNIQUE INDEX IF NOT EXISTS collection_remote_idx ON collection(remote_id)',
  'CREATE INDEX IF NOT EXISTS submission_remote_idx ON submission(remote_id)',
];
