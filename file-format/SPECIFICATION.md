# .DSC file format specification

Status: descriptive. This documents what DSC Drafter writes and accepts as of
`schema_version` 3. The application's own reader and writer are the reference.
Where this text and the application disagree, the application wins; please
report the difference.

Keywords: **SHALL / SHALL NOT** are requirements for a tool that writes a file
the app will open correctly. **SHOULD / SHOULD NOT** are strong recommendations.
**MAY** is optional. Statements marked *Uncertain* are not verified across
all object types; do not rely on them without checking a real file.

The table layout is in [schema.sql](schema.sql). Attribute names per object type
are in [object-types.md](../docs/reference/object-types.md). Neither is repeated here.

---

## 1. Container

- The file is a SQLite 3 database. Text is UTF-8. The app writes page size 4096
  and rollback-journal mode `DELETE`. A `<file>-journal` file next to the
  project means a write was interrupted. Leave it there: SQLite rolls it back on
  the next open.
- The app opens the file with `PRAGMA foreign_keys = ON`, so the `ON DELETE
  CASCADE` from `asset_registry` to `assets_image` and `assets_data` is active.
  Writers SHOULD enable foreign keys too.
- `auto_vacuum` SHALL NOT be changed (changing it rewrites the whole file). The
  app MAY `VACUUM` after a save when free pages pile up.
- The app keeps the file open while a document is open. External writers SHALL
  NOT write to a file that is open in DSC Drafter.
- Save is an in-place, full rewrite in one transaction. Every row of `objects`,
  `metadata`, the asset tables, the undo/redo stacks and the render caches is
  deleted and written again from memory. The consequences:
  - Rows or `metadata` keys that the app does not recognise are lost on the next
    save from the app.
  - Extra tables are not part of the format. A writer SHALL NOT rely on them
    surviving.

## 2. Tables

| Table | Role | Authority |
|---|---|---|
| `objects` | One row per document object. | Authoritative |
| `metadata` | Key/value strings: format version, upgrade markers, view state. | Authoritative (format keys) / preference (view keys) |
| `asset_registry` | One row per embedded binary asset: `id` (UUID), `type` (`image` or `data`), `name`. | Authoritative |
| `assets_image` | Bytes for `type='image'` assets. Also holds opaque binaries: PDFs, 3D models (`model/gltf-binary`, …); for those, `width`/`height` are 0. | Authoritative |
| `assets_data` | Bytes and provenance for `type='data'` assets: CSV, JSON and other data files a user or script stored in the drawing. | Authoritative |
| `undo_stack`, `redo_stack` | Saved undo/redo history, ordered by `position`. | Optional; see §10 |
| `viewport_renders` | Cached raster of each sheet viewport. | Derived cache |
| `sheet_previews` | Cached PNG thumbnail per sheet (`sheet_id` = a `PaperProperties` id). | Derived cache |

Column notes that the schema cannot show:

- `objects.id` is a lowercase, hyphenated UUID without braces. It is the
  object's permanent identity: links, undo entries and merges all refer to it.
- `objects.data` is declared `TEXT` but normally holds a **BLOB** (CBOR); see §4.
- `assets_data.checksum` is the hex SHA-256 of `data`. `imported_at` and
  `modified_at` are ISO-8601 UTC with milliseconds; `modified_at` MAY be `''`.
  `source_path` and `source_rel` are the original file's absolute path and its
  path relative to the project; either MAY be empty.
- `viewport_renders.state_key`, `visible` and `deps` encode a fingerprint
  of the viewport's state, the objects it shows and the objects it depends on.
  The grammar is internal and may change without notice. Treat these rows
  as opaque.

### 2.1 `metadata` keys

All values are TEXT. Numbers are decimal strings written with 17 significant digits.

| Key | Meaning |
|---|---|
| `schema_version` | `'3'`. Required. |
| `stroke_link_v`, `rig_links_v`, `seed_keys_v`, `rig_link_store_v`, `asset_type_keys_v` | Upgrade markers, value `'1'`; see §3. Builds older than a given marker do not write it. |
| `asset_catalog` | JSON: the user's folders for embedded assets and a colour per asset id. |
| `view_center_x`, `view_center_y`, `view_zoom`, `view_rotation` | Last 2D view. |
| `view3d_target_x/y/z`, `view3d_yaw`, `view3d_pitch`, `view3d_dist`, `view3d_ortho` | Last 3D camera. |
| `view_split_layout`, `view_frames`, `workspace`, `workspace_view`, `view3d_render_mode` | Window/viewport layout state (JSON or short strings). |
| `org_mode_0` … `org_mode_2`, `org_active_layer`, `org_active_type`, `org_active_department` | Organisation panel state and the active layer/class/department ids. |

View and layout keys are user-interface preferences. Readers MAY ignore them;
writers MAY omit them.

## 3. Versioning and load upgrades

- Readers SHOULD check `schema_version = '3'`. The app itself writes it but
  does not test it, and it was not bumped when payloads moved from JSON to CBOR,
  so a version-3 file can still hold JSON rows. A file without a `metadata`
  table predates version 3 and stores JSON payloads. Old files can also contain
  retired type names (for example `Layer`, `ClassTag`); current builds skip them.
- `schema_version` stays `'3'`. Format changes, breaking ones included, are
  handled by load-time upgrades and their markers, never by a version bump.
- An upgrade marker records that a one-time data migration has run. When the
  app opens a file with a marker missing, it runs that migration, and if the
  migration changed anything it **discards the saved undo history**. The markers
  do not describe the file's structure. Readers SHALL NOT require any of them.
- Writers SHALL preserve existing marker rows. Migrations are not no-ops on
  current data: for example, a missing `stroke_link_v` unlinks strokes that
  differ from their class, and a missing `rig_link_store_v` drops old
  hoist-on-chord hangs. A writer that creates a file from scratch SHOULD copy
  the marker rows from a file saved by the same app build.
- Enum integers are append-only and attribute names are stable. When an
  attribute is renamed, the app maps the old name on load. Example:
  `Viewport.ClassVisibility` → `ObjectTypeVisibility`; `DataTag.PropertyName` →
  `AttributeName`; `DataTag.TextHeight` → `FontSize` (pt = value / 254).
  Writers SHALL use current names.

## 4. Object rows and payload encoding

- `type_name` is the internal type name, for example `LineObject`,
  `RectangleObject`, `SceneGroup`, `LightingDevice`, `GeneralSceneDescription`.
  The public name used by `object-types.md` and the `dsc` API is derived from it:
  - `DesignLayer` → `Layer`
  - `ObjectType` → `Class`
  - `GeneralSceneDescription` → `Container`
  - `SceneGroup` → `Group`
  - otherwise a trailing `Object` is removed (`LineObject` → `Line`)
- The app skips (with a warning) rows whose `type_name` it does not know, and
  drops them on the next save.
- `data` is one map of attribute name → value:
  - **CBOR** (RFC 8949) in all files from current builds. The first byte is
    `0xA0`–`0xBF` (a map). Stored as a BLOB.
  - **JSON** text in legacy files. The first byte is `{`.

  Readers SHALL accept both and tell them apart by the first byte. Writers SHALL
  write CBOR.
- The reserved key `@ptimes` holds a map of attribute name → Unix seconds
  (uint32) of that attribute's last edit. It is used when merging document
  versions. Writers SHOULD set `@ptimes[name]` to the current time for every
  attribute they change, and MAY omit `@ptimes` entirely.
- Missing attributes take the type's default on load. The app ignores unknown
  keys and drops them on the next save. Writers MAY omit any attribute whose
  default is wanted.
- Common attributes on every scene object:
  - `Label`, `Visible`, `Locked`
  - `ModifiedAt`: double, milliseconds since the Unix epoch; 0 = unknown
  - `SortKey`: drawing order within a stack, a fractional-index string; an
    empty key is filled in on load. On the model, layer `StackOrder` (and
    department/class rank) sort before `SortKey`; on sheets, `SortKey` orders
    the sheet's content
  - `Location`, `Rotation`, `Scale`: the transform, see §7
  - the links `DesignLayer`, `ObjectType`, `Department`, `ParentGroup`,
    `AttachParent`, `ParentAsset`
  - `SourceFile`: the path of the file the object was imported from, if any
  - `RigLinks` (JSON string) and `RigLinkHosts` (`LinkList`): rig connections,
    present only when non-empty (§8.3)

## 5. Attribute value encoding

The "Storage" column in `object-types.md` gives each attribute's kind.

| Storage kind | Encoded as |
|---|---|
| `Float` | float64 |
| `Int` | integer |
| `Bool` | boolean |
| `String` | text string |
| `FloatList` / `IntList` / `StringList` | array |
| `Vector` | `[x, y, z]` float64 |
| `VectorList` | `[[x, y, z], …]`; see §9 for the packed form used by mesh soups |
| Placement | `{"position": [x, y, z], "rotation": [w, x, y, z]}` (unit quaternion) |
| `Link` | UUID string; the nil UUID `00000000-0000-0000-0000-000000000000` (or `""`) = no link |
| `LinkList` | array of UUID strings |

- **Colours** are `Int`: signed 32-bit ARGB. For example `-16777216` = `0xFF000000`
  is opaque black and `-1` is opaque white. `0` (fully transparent) is used as
  "unset" by attributes that have an unset state, such as `MaterialColor`.
- **Enums** are `Int`. Values are append-only. Known tables:
  - `StrokeStyle`: 0 Solid, 1 Dashed, 2 Dotted, 3 Dash-Dot, 4 Dash-Dot-Dot
  - `FillType`: 0 solid, 1 texture, 2 gradient
  - `PaperProperties.Unit`: 0 mm, 1 cm, 2 inch; this sets display only, lengths stay mm
  - Text `Alignment`: 0 Left, 1 Centre, 2 Right, 3 Justify (rendered as Right)
  - Text `VerticalAnchor`: 0 Top, 1 Middle, 2 Bottom
  - Text `ListType`: 0 None, 1 Ordered, 2 Unordered
  - Text `DynamicFlags` (bit flags): 1 invisible, 2 constant, 4 verify, 8 preset
  - Dimension `Alignment`: 0 Left, 1 Centre, 2 Right
  - Dimension `Unit`: −1 document unit, 0 mm, 1 cm, 2 m, 3 ft, 4 in, 5 ft-in,
    6 yd, 7 km; `Precision` is a count of decimal places. Dimensions have no
    arrow or text-placement enum: arrowheads are fixed, sized by `ArrowSize`,
    and text placement is the `TextOffset` vector.
  - Leader `LeaderShape`: 0 Straight, 1 Elbow, 2 Curved
  - Leader `LeaderObjectEnd` / `LeaderTagEnd`: 0 None, 1 Filled arrow,
    2 Open arrow, 3 Dot, 4 Tick
  - Leader `LeaderTagAttach`: 0 Nearest edge, 1 Style origin; `LeaderStrokeStyle`
    uses the `StrokeStyle` table

  Other enums are not tabulated. Write only values you have seen the app write.
- **JSON-in-string attributes.** Some `String` attributes hold JSON, for example
  `InstanceSchema`, `AttributeOverrides` and gradient/clip definitions. Treat
  them as opaque unless documented, and keep them valid JSON when you copy them.
- **Dangling links.** A link whose target id is not in `objects` loads as "no
  link". The app keeps the id and writes it back unchanged. Readers SHALL
  tolerate unresolved ids; older files and templates contain them.

## 6. Units and axes (stored vs public)

The file stores **internal units**. These are not the `dsc` API units in
`conventions.md`:

| Quantity | Stored | Public (`dsc`) | Conversion |
|---|---|---|---|
| Length / coordinate | scene unit (su) = 0.1 mm | mm | mm = su / 10 |
| Plan axes | X right, **Y down**, Z up | X right, Y up, Z up | point: (x/10, −y/10, z/10); direction: negate Y |
| `Rotation` (Euler, radians) | (rx, ry, rz) | degrees | (−deg rx, deg ry, −deg rz) |
| Arc angles (`StartAngle`, `EndAngle`) | radians; arc point = `Center + r·(cos θ, −sin θ)` in stored (Y-down) axes, so θ runs counter-clockwise on plan | degrees | see note |
| Pan/tilt and schema `Angle` quantities | radians | degrees | deg, no sign change |
| `CameraYaw`, `CameraPitch` | degrees | degrees | none |
| Polyline `Bulges` | bulge factor | bulge factor | negate |
| Colour | signed ARGB int | `"#AARRGGBB"` | — |
| Weight | kg | kg | none |
| Text `FontSize` | points | points | none; see text note |

- The "Unit" column of `object-types.md` tells you which attributes are
  lengths, points or angles. A blank unit means the API passes the value through
  unchanged. The geometric attributes below have a blank unit but are still
  stored in internal units (su, Y down, or radians). Convert them as in the
  table above:
  - su points/vectors (Y down): `Rectangle.Corner1`/`Corner2`; `Point1`/`Point2`
    on linear and aligned dimensions; `Endpoint1SourceCoordinate` /
    `Endpoint2SourceCoordinate` on dimensions; `DataTagInstance.AttachLocal`
    and `TagOffset`; `SceneObject3D.MeshEdges`; `OriginOffset` on rig members
    and assets
  - su lengths: ellipse semi-axes; `LeaderShoulder`, `LeaderMarkerSize`,
    `LeaderObjectGap` on annotations
  - `LeaderBend`: su in the leader's chord frame (x along the chord, y across it)
  - radians: `LightingDevice` `PanMin`, `PanMax`, `TiltMin`, `TiltMax`
- *Arc angles:* θ is the usual counter-clockwise plan angle, so the public
  value is +deg θ. The `dsc` API currently reports `StartAngle`/`EndAngle` as
  −deg; that is a known API bug. Derive arc geometry from the formula above.
- *`DimLineAngle`:* the measurement direction is `(cos θ, sin θ)` in stored
  Y-down axes, so a positive value turns clockwise on plan; public = −deg θ.
- *Text size:* `FontSize` is in points. On the model, 1 pt = 254 su (25.4 mm,
  one inch per point of drawing text). On sheet content, title-block parts and
  data-tag styles, 1 pt = 254/72 su (a true printed point). See also
  `PaperTextScale` (§8.1).
- `StrokeWidth` is a cosmetic screen width (px; pt × 96/72). It is not a length.
- **Paper space.** Objects on a sheet use the same su (0.1 mm on paper).
  `PaperProperties` margins are in **mm** (`Margin*`). The page size comes from
  `PaperSize` (0 A4, 1 A3, 2 A2, 3 A1, 4 A0, 5 Letter, 6 Legal, 7 Tabloid,
  8 Custom) and `Orientation` (0 portrait, 1 landscape). `CustomWidth` /
  `CustomHeight` (mm) apply only when `PaperSize` is Custom. A viewport's drawing scale is stored on the
  `Viewport` object, not on the sheet.

## 7. Transforms and hierarchy

- Geometry attributes (points, corners, vertices) are in the object's **local
  frame**. The object's own transform places that frame:
  `local = T(Location) · Rz · Ry · Rx (Rotation, radians) · S(Scale)`.
  2D rotation is `Rotation.z`.
- The world matrix is `parent.world · local`. The parent is `AttachParent` if
  that link resolves to an object, otherwise `ParentGroup`, otherwise none. `Location` is
  therefore in the parent's frame. The chain is acyclic.
- Rig members (`RigMemberObject`) shift their origin by `OriginOffset`: the
  effective location is `Location + R·S·(−OriginOffset)`, with R and S from
  `Rotation` and `Scale`. No other type alters its local transform. (`Asset`
  also stores an `OriginOffset`; it is copied into the members and does not
  move the placement.)
- Writers SHALL NOT create cycles through `ParentGroup` or `AttachParent`.

## 8. Object model

### 8.1 Containers (model and sheets)

- `GeneralSceneDescription` ("Container") is one drawing canvas:
  - `PaperSetup` = nil → the **model**.
  - `PaperSetup` = a `PaperProperties` id → that **sheet**. Each sheet has its
    own container.
- `Objects` (`LinkList`) lists every object on that canvas, including group
  members, as a flat list. A placed object SHALL appear in exactly one
  container's `Objects`.
- Sheet containers hold only 2D objects, groups and `Actor` placements
  (viewports, annotation, title blocks).
- If a file has sheets but no containers (older files and templates), the app
  creates the containers on open and adopts every scene object into the model.
- `PaperTextScale` on the model container: 1 = sheet text sizes are true
  printed points. If it is missing or below 1, the app converts all sheet text
  once on open (× 72) and sets it to 1. A writer creating a model container
  SHALL set it to 1.

### 8.2 Organisation

- `DesignLayer`, `ObjectType` (a "class") and `Department` objects each carry
  `Name`, `Visibility` and `StackOrder`.
  - `ObjectType.Parent` forms the class tree.
  - `ObjectType.AttributeSchema` holds the class's attribute schema.
- Every **model** object links to one of each through `DesignLayer`,
  `ObjectType` and `Department`. Writers SHALL give every new model object a
  `DesignLayer` that exists. Sheet content and asset-definition children leave
  these links nil; the app clears them from sheet content on open.
- `Visibility` is a Float (0.0 hidden … 1.0 fully visible). `StackOrder` is
  an int (lower draws behind). The app's default organisation objects are recognised by stored
  keys, not by their names. Writers SHOULD reuse the existing default
  layer/class rather than create look-alikes.

### 8.3 Groups, assets and instances

- `SceneGroup.Children` lists the members. Each member's `ParentGroup` links
  back to the group. Both sides SHALL agree.
- `Asset` is a reusable definition (symbol, equipment or title-block part):
  - `ChildObjects` lists the definition's objects.
  - Each of those objects has `ParentAsset` = the asset. They are not placed on
    any canvas.
- Placements of an asset:
  - `AssetInstance` places an asset via `SymbolAsset`.
  - `Actor` places one via `AssetDef`, with optional `AttributeOverrides` (JSON: `{childId: {attrName: value}}`).
- `EquipmentObject` and `LightingDevice` carry `InstanceSchema`, a JSON string
  that defines extra attributes. The values of those extra attributes are stored
  as ordinary keys in the same payload (for example `width`, `address`).
  Keep the schema and its value keys together. The `InstanceSchema` grammar is
  internal and not specified: copy it unchanged, edit equipment through the app
  or the `dsc` API.
- Rigging (`RigMemberObject`, `HoistObject`, connectors) stores connections
  as rig links: the `RigLinks` JSON string plus the `RigLinkHosts` link list,
  both omitted when empty. `Connection` is a retired type: newer builds convert it on
  load.
  - `RigLinks`: a JSON array, one entry per link carried by this object:
    `id` (UUID), `type` (e.g. `"hanging"`, `"clamp"`, `"end-to-end"`,
    `"truss-joint"`), optional `label`/`point`/`connector`/`kind`, `at`
    ([x,y,z] carrier-local su, Y down), `targets` (array of {`host` UUID,
    `connector`, `name`, `kind`, `at` host-local su}), optional sparse
    `settings` {`station` su, `angle` radians, `pin` bool}, `marks` (strings
    such as `"lock"`, `"user"`) and `auto` (bool). Legacy entries use
    `host`/`hostPoint`/`hostAt` for a single target.
  - `RigLinkHosts`: the distinct host ids, kept in step with `targets`.
  - The app drops entries without an id or host, and unknown keys, when it
    rewrites them.
  - This storage is being reworked in the 0.5 release and is likely to change.
    Prefer editing rigging through the app or the `dsc` API.

### 8.4 Core types not in object-types.md

`object-types.md` covers drawing objects only. Main attributes of the others:

| Type | Main attributes |
|---|---|
| `GeneralSceneDescription` | `Objects`, `PaperSetup`, `PaperTextScale` |
| `DesignLayer` | `Name`, `Description`, `Visibility`, `Locked`, `StackOrder`, `DesignLayerScale` |
| `ObjectType` | `Name`, `Parent`, `AttributeSchema`, class default stroke/fill (stored under both `StrokeColor`/`StrokeColour` and `FillColor`/`FillColour`) |
| `PaperProperties` | `PaperSize`, `Orientation`, `CustomWidth`, `CustomHeight`, `Margin*`, `Unit`, `TitleBlockLayout` |
| `ProjectInfo` | `ProjectName`, `Client`, `Venue`, `Company`, `DrawnBy`, `CheckedBy`, `Revision`, `CustomFieldNames`/`Values`, `DisplayUnit`, `DefaultTitleBlockLayout` |
| `Asset` | `ChildObjects`, `EquipmentType`, plus symbol/GDTF fields |

*Uncertain:* this list is not exhaustive. Decode a real file to see every key a type writes.

### 8.5 Paperwork

- A sheet is one `PaperProperties` object plus its container.
  - `PaperProperties` holds paper size, orientation and mm margins, and links a
    `TitleBlockLayout`.
  - `ProjectInfo` holds the project's title-block fields.
- `Viewport` objects on a sheet show the model through a crop.
- The sheet's `TitleBlockInstance` is generated from its `TitleBlockLayout`.
  The app regenerates it on open from the sheet's layout link.

### 8.6 Custom data from SDK scripts

- The SDK has no custom object types. Scripts persist data only through the
  built-in types, through the equipment schema fields of §8.3, and through
  data files (`dsc.data` → `asset_registry` + `assets_data`). All of these
  round-trip through the file like any other content.

## 9. Geometry and binary content

- **2D geometry** is stored as attributes, in local su:
  - `StartPoint`/`EndPoint`, `Center` + `Radius`
  - `Corner1`/`Corner2`
  - `Points` + `Bulges` (polylines)
  - spline control/fit points
- **3D meshes (`SceneObject3D`).** Each object has one of two sources:
  - an **imported model**: `MeshAssetId` → an `asset_registry` id whose bytes
    are in `assets_image`. `MeshFormat` is the file extension (empty =
    `glb`). `MeshPartKey` names one part mesh of a multi-part import (its
    position is baked into the part's vertices). `MeshLocalMin`/`Max` are its
    local bounds; equal values mean unset.
  - **inline soups**:
    - `MeshVertices` is a triangle soup: 3 vertices per triangle, local su.
    - `MeshEdges` is a line-segment soup: 2 vertices per segment, used for the
      hidden-line drawing.
    - Either may be a nested `[[x,y,z],…]` array or a CBOR **byte string**
      of packed little-endian float64 triplets (`x y z x y z …`). Readers
      SHALL accept both. Current builds write the packed form when non-empty
      and `[]` when empty.
  - Either way, the effective local vertex is `vertex − PivotOffset`.
  - `MeshRole` 1 marks a boolean (CSG) result; `CsgInputHash` fingerprints its
    inputs.
- Soups that the app can recompute are not saved. This covers soups owned by
  `ComputedGeometryObject`, `StageObject` and similar generators; they are
  rebuilt on load. Boolean (CSG) results are saved and checked against their
  inputs on load.
- **Images and PDFs**: `ImageObject.SourceAssetId` / `PdfObject` reference
  `assets_image`. A few small thumbnails are stored inline as base64 PNG
  strings (for example `CardThumbnail`).
- Assets are never garbage-collected: an asset stays in the file even when no
  object references it any more. Writers MAY remove unreferenced assets. Writers
  that add an asset SHALL insert `asset_registry` first, then the bytes row with
  the same `asset_id`.

## 10. Authoritative, derived and cached data

| Data | Status | External writers |
|---|---|---|
| `objects` rows, asset tables, `schema_version`, upgrade markers | Authoritative | Edit with care; keep consistent (§11). |
| Computed mesh soups, generated parts (title block instance, composite parts) | Derived; rebuilt by the app | SHOULD NOT edit; edit the source object. |
| `viewport_renders`, `sheet_previews` | Cache | SHALL delete all rows after changing any object. |
| `undo_stack`, `redo_stack` | History: internal JSON transactions stored as TEXT; only the last 100 steps by default | SHALL delete all rows after changing any object. Replaying old history onto changed objects corrupts the document. |
| View/layout `metadata` keys | Preference | MAY ignore. |

## 11. Rules for modifying a file outside the app

A writer SHALL:

1. Close the document in DSC Drafter first, and work on a copy when possible.
2. Write inside one SQLite transaction, with `foreign_keys` on.
3. Keep every existing `id`. Create new ids as random (v4) UUIDs.
4. Write payloads as CBOR maps using current attribute names, stored units (§6)
   and the encodings in §5.
5. Keep links consistent in both directions:
   - container `Objects`
   - group `Children` ↔ `ParentGroup`
   - `Asset.ChildObjects` ↔ `ParentAsset`
6. Give every new model object an existing `DesignLayer`, and list every new
   placed object in exactly one container.
7. Clear `undo_stack`, `redo_stack`, `viewport_renders` and `sheet_previews`.
8. Preserve `schema_version`, the upgrade markers and any keys or attributes
   it does not understand (the app may drop them later, but a third-party tool
   SHALL NOT).

A writer SHALL NOT change `auto_vacuum`, page size or the journal mode, and
SHALL NOT add object types.

Read-only consumers need only §4–§7. For exact world geometry of composite
objects, run inside the app with the `dsc` API.

## 12. Known limits and compatibility

- Not every type's attribute semantics are documented here. `object-types.md`
  lists names and storage kinds; meaning comes from the `dsc` API docs and the
  app's behaviour.
- Rig links, `InstanceSchema`, undo transactions and the render-cache keys are
  internal and may change without a `schema_version` change.
- Files from newer builds can contain types and attributes that older builds
  drop on save.
- Large projects can be hundreds of MB, mostly mesh soups and embedded
  models. Read `objects` in a streaming fashion. Select `id`/`type_name`
  before `data`.
