-- DSC Drafter native project file (.DSC): SQLite schema, schema_version 3.
-- Extracted programmatically from sqlite_master of a file saved by DSC Drafter
-- (regenerate: SELECT sql FROM sqlite_master WHERE type='table').
-- Semantics: see SPECIFICATION.md. Implicit PRIMARY KEY indexes are not listed.
-- The application creates every table with CREATE TABLE IF NOT EXISTS on open,
-- so a file saved by an older version can lack a table or column.

CREATE TABLE objects (
  id        TEXT PRIMARY KEY,
  type_name TEXT NOT NULL,
  data      TEXT NOT NULL
);

CREATE TABLE metadata (
  key   TEXT PRIMARY KEY,
  value TEXT NOT NULL
);

CREATE TABLE undo_stack (
  position INTEGER PRIMARY KEY,
  data     TEXT NOT NULL
);

CREATE TABLE redo_stack (
  position INTEGER PRIMARY KEY,
  data     TEXT NOT NULL
);

CREATE TABLE asset_registry (
  id    TEXT PRIMARY KEY,
  type  TEXT NOT NULL,
  name  TEXT NOT NULL
);

CREATE TABLE viewport_renders (
  viewport_id TEXT PRIMARY KEY,
  state_key   TEXT NOT NULL,
  source_rect TEXT NOT NULL,
  visible     TEXT NOT NULL,
  deps        TEXT NOT NULL,
  png         BLOB NOT NULL
);

CREATE TABLE sheet_previews (
  sheet_id TEXT PRIMARY KEY,
  png      BLOB NOT NULL
);

CREATE TABLE assets_image (
  asset_id   TEXT PRIMARY KEY REFERENCES asset_registry(id) ON DELETE CASCADE,
  mime_type  TEXT NOT NULL,
  width      INTEGER NOT NULL,
  height     INTEGER NOT NULL,
  data       BLOB NOT NULL
);

CREATE TABLE assets_data (
  asset_id      TEXT PRIMARY KEY REFERENCES asset_registry(id) ON DELETE CASCADE,
  format        TEXT NOT NULL,
  mime_type     TEXT NOT NULL,
  source_path   TEXT NOT NULL,
  source_rel    TEXT NOT NULL,
  original_name TEXT NOT NULL,
  imported_at   TEXT NOT NULL,
  modified_at   TEXT NOT NULL DEFAULT '',
  checksum      TEXT NOT NULL,
  data          BLOB NOT NULL
);
