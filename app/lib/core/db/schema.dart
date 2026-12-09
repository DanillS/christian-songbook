/// Extra tables/indexes used by the app on top of the seed database.
/// Mirrors `content_cli/src/songbook_cli/build.py`; all statements are idempotent.
library;

/// Content tables shipped in the seed.  They are created here as well so an
/// empty/in-memory database has the same shape as a real one (tests, previews).
const List<String> kContentSchema = [
  '''
  CREATE TABLE IF NOT EXISTS meta (
    key   TEXT PRIMARY KEY,
    value TEXT NOT NULL
  )
  ''',
  '''
  CREATE TABLE IF NOT EXISTS book (
    id          INTEGER PRIMARY KEY,
    title       TEXT    NOT NULL,
    prefix      TEXT    NOT NULL UNIQUE,
    language    TEXT    NOT NULL DEFAULT 'ru',
    description TEXT,
    sort_order  INTEGER NOT NULL DEFAULT 0
  )
  ''',
  '''
  CREATE TABLE IF NOT EXISTS song (
    id         INTEGER PRIMARY KEY,
    idx        TEXT     NOT NULL UNIQUE,
    book_id    INTEGER  REFERENCES book(id) ON DELETE CASCADE,
    number     INTEGER  NOT NULL,
    title      TEXT     NOT NULL,
    title_norm TEXT     NOT NULL,
    song_key   TEXT     NOT NULL,
    tempo      INTEGER  NOT NULL,
    meter      TEXT     NOT NULL,
    chords     TEXT     NOT NULL DEFAULT '[]',
    audio      TEXT,
    sheet      TEXT,
    credit     TEXT,
    language   TEXT     NOT NULL DEFAULT 'ru',
    created_at INTEGER  NOT NULL,
    updated_at INTEGER  NOT NULL,
    revision   INTEGER  NOT NULL DEFAULT 1
  )
  ''',
  '''
  CREATE TABLE IF NOT EXISTS stanza (
    song_id  INTEGER NOT NULL REFERENCES song(id) ON DELETE CASCADE,
    position INTEGER NOT NULL,
    type     TEXT    NOT NULL,
    text     TEXT    NOT NULL,
    PRIMARY KEY (song_id, position)
  )
  ''',
  '''
  CREATE TABLE IF NOT EXISTS song_translation (
    song_id    INTEGER NOT NULL REFERENCES song(id) ON DELETE CASCADE,
    locale     TEXT    NOT NULL,
    title      TEXT    NOT NULL,
    body       TEXT    NOT NULL,
    engine     TEXT    NOT NULL DEFAULT 'google',
    updated_at INTEGER NOT NULL,
    PRIMARY KEY (song_id, locale)
  )
  ''',
  '''
  CREATE INDEX IF NOT EXISTS song_translation_locale_idx
    ON song_translation(locale, song_id)
  ''',
  '''
  CREATE TABLE IF NOT EXISTS tag (
    id    INTEGER PRIMARY KEY AUTOINCREMENT,
    slug  TEXT NOT NULL UNIQUE,
    title TEXT NOT NULL
  )
  ''',
  '''
  CREATE TABLE IF NOT EXISTS song_tag (
    song_id INTEGER NOT NULL REFERENCES song(id) ON DELETE CASCADE,
    tag_id  INTEGER NOT NULL REFERENCES tag(id) ON DELETE CASCADE,
    PRIMARY KEY (song_id, tag_id)
  )
  ''',
  '''
  CREATE TABLE IF NOT EXISTS song_term (
    song_id INTEGER NOT NULL REFERENCES song(id) ON DELETE CASCADE,
    term    TEXT    NOT NULL,
    weight  REAL    NOT NULL,
    PRIMARY KEY (song_id, term)
  )
  ''',
  '''
  CREATE TABLE IF NOT EXISTS term_idf (
    term TEXT PRIMARY KEY,
    idf  REAL NOT NULL,
    df   INTEGER NOT NULL
  )
  ''',
  '''
  CREATE TABLE IF NOT EXISTS song_norm (
    song_id INTEGER PRIMARY KEY REFERENCES song(id) ON DELETE CASCADE,
    norm    REAL NOT NULL
  )
  ''',
  '''
  CREATE VIRTUAL TABLE IF NOT EXISTS song_fts USING fts5(
    title,
    body,
    tokenize = 'unicode61 remove_diacritics 2'
  )
  ''',
];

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
  CREATE TABLE IF NOT EXISTS recent_song (
    song_id   INTEGER PRIMARY KEY,
    opened_at INTEGER NOT NULL
  )
  ''',
  '''
  CREATE TABLE IF NOT EXISTS song_override (
    song_id       INTEGER PRIMARY KEY,
    key_override  TEXT,
    tempo_override INTEGER,
    updated_at    INTEGER NOT NULL
  )
  ''',
  '''
  CREATE TABLE IF NOT EXISTS performance (
    id            INTEGER PRIMARY KEY AUTOINCREMENT,
    song_id       INTEGER NOT NULL,
    performed_at  INTEGER NOT NULL,
    song_key      TEXT NOT NULL,
    tempo         INTEGER NOT NULL
  )
  ''',
  '''
  CREATE TABLE IF NOT EXISTS downloaded_note (
    book_prefix TEXT NOT NULL,
    idx         TEXT NOT NULL,
    title       TEXT NOT NULL,
    path        TEXT NOT NULL,
    position    INTEGER NOT NULL DEFAULT 0,
    PRIMARY KEY (book_prefix, idx, position)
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
  'CREATE INDEX IF NOT EXISTS recent_song_time_idx ON recent_song(opened_at DESC)',
  'CREATE INDEX IF NOT EXISTS performance_song_idx ON performance(song_id, performed_at DESC)',
];
