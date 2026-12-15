# dsc.presets

Schema presets: named value sets for an object type's schema (a library truss is one): read, make, save to the User Library, apply.

## `apply(object: object, preset: object) -> None`

Set an equipment object's schema fields from a preset of the SAME type (only
the fields the preset holds change). Undoable with the run. Raises ValueError,
naming the fields, if the object's schema lacks any of the preset's keys
(rather than silently applying nothing). A placed stage deck is accepted (the
values land on its plan child and the deck regenerates). On a copy placed
from an asset (a Library-placed truss, a bound LED wall), a preset that would
change a field the asset owns raises ReadOnlyError and applies nothing: give
that copy its own asset first (a = obj.make_unique(); a.set(key, value) per
field, only this copy follows), or use obj.asset.set to change every copy.
Example (a drawn Straight truss carries no asset, so every field applies):
  truss = dsc.ops.rigging.place_truss((0, 0), length=3000)
  dsc.presets.apply(truss, dsc.presets.list('Straight Truss', '290')[0])

## `delete(id: str, *, library: str = 'user') -> str`

Delete one preset row from a library ('user' or 'staging') by the row id
list()/save() returned (or a stable key given to save(id=...)). Only preset
rows can be deleted; anything else raises ValueError. Returns the row id.
Runs after the script finishes, in order with this run's save() calls (a row
saved earlier in the same script can be deleted); a failed run deletes nothing.
Example: dsc.presets.delete('box-400-3m', library='staging')

## `fields(type: str) -> list`

The fields a preset of `type` can set: a list of {key, label, kind ('number' /
'integer' / 'bool' / 'text' / 'list'), unit ('mm', 'deg' or ''; a 'list' field's
unit is each element's), options (allowed text values, empty = any),
description}. A 'list' field takes a list of numbers; a free 'text' field that
holds JSON (a truss's 'finishes' or 'connectionPoints') also takes the list or
dict itself and stores it as JSON text.
Example: [f['key'] for f in dsc.presets.fields('Straight Truss')]

## `get(item: object) -> dict`

One preset as a dict: from a dsc.presets.list / dsc.library.search result or a
(source, id) pair (read from the library), or a preset dict (validated). The
dict includes 'style_id' — the style identity a saved style carries ('' for a
plain preset), distinct from the library row 'id'/'source' that list() adds.

## `list(type: object = None, text: str = '', *, library: object = None) -> list`

The presets in the content library, optionally of one `type` and matching
`text` (name or folder). Each is a preset dict plus {id, source, folder}.
`library` ('user' or 'staging') keeps only that library's rows (source
'global' / 'dsc-library-staging'); None = every mounted library.
Example: [p['name'] for p in dsc.presets.list('Straight Truss', '290')]

## `make(type: str, name: str, values: object = None, *, segments: object = None) -> dict`

Build a preset dict {type, name, values}, checking every value against the
type's schema (unknown field, wrong kind or a value outside a choice raises).
Nothing is saved — pass it to save() to add it to the library.
segments= makes a Circular Truss CIRCLE SET (a published circle / partial
arc placed whole by dsc.ops.rigging.place_circle_set): the segment rows in
ring order, [{'row': '<row id>', 'count': n}, ...] (or (id, n) pairs / ids /
list() rows) — row ids as save()/list() return them, e.g.
'authored-tc-arc-90'. The set references those rows (never copies them), so
a segment edit reaches every placed ring; `values` hold only circle-level
fields (model, itemCode, outerDiameter, circleSegments, ...). The dict then
has a 'segments' list.
Example: ring = dsc.presets.make('Circular Truss', 'Ø6 m circle',
             {'outerDiameter': 6290, 'circleSegments': 4},
             segments=[{'row': 'authored-tc-arc-90', 'count': 4}])
Example: p = dsc.presets.make('Straight Truss', '400 Box — 3 m',
             {'crossSectionShape': 'Square', 'width': 400, 'height': 400,
              'chordDiameter': 50, 'length': 3000})

## `of(object: object, name: object = None) -> dict`

Capture an equipment object's current schema values as a preset dict (named
after the object unless `name` is given) — configure one, then save() it.
Example: dsc.presets.save(dsc.presets.of(truss, 'My 400 Box'), folder='Truss/Mine')

## `save(preset: object, folder: str = '', *, library: str = 'user', id: object = None) -> str`

Save a preset to a library under `folder` (e.g. 'Truss/Mine') — it then lists
with the type's other items, so tools pick it like any library row (the Truss
tool's picker shows a saved Straight Truss preset). Returns the row id.
library='user' (default) writes the User Library; library='staging' writes the
dev staging catalog (developer licence + a mounted catalog, else RuntimeError).
id='<key>' saves under the stable row id 'authored-<key>' (key: lowercase
letters, digits, '.', '_', '-' — given in any case, it is lowercased; a leading
'authored-' is accepted) and makes '<key>' the style id, so a re-run updates
the same row instead of adding one. Without id, a dict from list()/get() of
the same library updates its row; otherwise a new row. On update a User
Library row keeps its folder; a staging row moves to a non-empty `folder`.
Runs after the script finishes; a failed run saves nothing.
Example: dsc.presets.save(dsc.presets.make('Straight Truss', '400 Box — 3 m',
             {'width': 400, 'height': 400, 'length': 3000}), folder='Truss/Mine')
         dsc.presets.save(p, 'Truss/Box', library='staging', id='box-400-3m')

## `types() -> list`

The object type names a preset can be made for, e.g. 'Straight Truss', 'Hoist'.
