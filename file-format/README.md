# DSC Drafter native file format (.DSC)

A `.DSC` file is one DSC Drafter project: the model, sheets, organisation
(layers, classes, departments), embedded assets and the undo history. It is a
**SQLite 3 database**. Any SQLite library can open it; you need no DSC Drafter
code to read it.

These documents are written mainly for AI coding agents and tool authors who need
to inspect or (carefully) modify `.DSC` files outside the app.

## Documents

| File | What it gives you |
|---|---|
| [SPECIFICATION.md](SPECIFICATION.md) | Semantics that the schema does not show: payload encoding, units, transforms, object model, read/write rules, limits. **Read before writing.** |
| [schema.sql](schema.sql) | The exact SQL schema, extracted from a saved file's `sqlite_master`. |
| [examples/](examples/) | Small real files to inspect. |
| [../docs/reference/object-types.md](../docs/reference/object-types.md) | Attribute names, storage kinds and *public* units for every drawing object type. |
| [../docs/conventions.md](../docs/conventions.md) | Public (scripting API) units and axes. The file stores different units; see SPECIFICATION.md §6. |

## Identifying a file

A file is a DSC Drafter project when all of these hold:

1. It starts with the 16-byte SQLite header `SQLite format 3\0`.
2. It has the tables `objects` and `metadata`.
3. `SELECT value FROM metadata WHERE key = 'schema_version'` returns `'3'`.

`PRAGMA application_id` and `PRAGMA user_version` are both `0` and do not
identify the format. The extension is conventionally `.DSC` (case varies).

## Versioning

- `metadata.schema_version` is the container version. Every current build
  writes `'3'`. Files without a `metadata` table come from very early builds.
- `schema_version` stays `'3'`: format changes, including breaking ones, do not
  bump it. Features are added without bumping that number. Newer builds add tables,
  columns, attributes and object types; older builds ignore what they do not
  know. One-time load upgrades are recorded as marker rows in `metadata`
  (SPECIFICATION.md §3).
- There is no forward-compatibility guarantee: a file saved by a newer build may
  lose data when an older build opens and re-saves it.

## Quick access

```python
import sqlite3, json
import cbor2  # or any CBOR decoder

db = sqlite3.connect("file:project.DSC?mode=ro", uri=True)  # read-only
print(db.execute("SELECT value FROM metadata WHERE key='schema_version'").fetchone())

def payload(raw):
    raw = raw if isinstance(raw, bytes) else raw.encode()
    return json.loads(raw) if raw[:1] == b"{" else cbor2.loads(raw)  # legacy JSON or CBOR

for oid, type_name, data in db.execute("SELECT id, type_name, data FROM objects"):
    attrs = payload(data)          # {"Label": ..., "Location": [x, y, z], ...}
    print(type_name, oid, attrs.get("Label"))
```

To list object counts by type, use
`SELECT type_name, count(*) FROM objects GROUP BY type_name`. This touches only
the `type_name` column, so it stays fast. Never `GROUP BY` or `length()` over
`data` on large files; use `octet_length(data)` instead.

To read a live drawing from a script or AI client inside the running app, use
the `dsc` Python API instead (see the [main README](../README.md)). It converts
units for you and keeps the document consistent.
