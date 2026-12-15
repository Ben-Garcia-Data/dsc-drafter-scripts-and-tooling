# dsc API changelog

## Unreleased
- Equipment list: `doc.equipment_list(*, objects=None, group_by='category',
  accessories=False, visible_only=True)` returns the File > Export > Equipment List
  lines as dicts (section, header, category, make, model, part_number, size, width /
  depth / height in mm, weight in kg - None when unknown - quantity, accessories);
  placed custom assets list under 'Custom Asset'. `accessories=[...]` family names
  match ignoring case; an unknown family raises ValueError.
  `doc.export_equipment_list(path, *, ..., title=None)` writes the same CSV as the
  dialog and returns {'path', 'counts': {'lines', 'items'}, 'warnings', 'notes'}.
  Both run headless. (Reference and stubs need regenerating with `gen_docs.py`.)
- Shorter output for agents. `doc.objects()` takes `within=(xmin, ymin, xmax, ymax)`
  (plan bounds touching the rect) and `top_level=True` (no group / composite
  members). `dsc.table(objects, *columns, limit=60)` and `ObjectSet.table()` return a
  one-row-per-object text table (id prefix, type, name, layer, at, size, rot by
  default; any property, attribute name or function as a column). `doc.get()` accepts
  a unique id prefix of 6+ characters, as does the MCP `screenshot` tool's `objects=`.
  `bounds3d` / `mesh_bounds` are still dicts but print as `Bounds3d(center=…, size=…)`.
  `obj.attributes()` leaves out unset values (None, '', empty lists) unless
  `empty=True`. `dsc.help()` / the `docs` tool list one line per member with
  annotation-free signatures, and a property topic (`help('Object.bounds3d')`) prints
  its docstring. MCP `run_python` rounds long float reprs in its output to 4 decimals
  (`exact=true` keeps them) and cuts output past `max_output` characters (default
  8000) in the middle; `screenshot` returns at most `max_size` px (default 1024) on
  the long side. (Reference and stubs need regenerating with `gen_docs.py`.)
- Circle sets: a published circle (or partial arc) of Circular Truss is a library
  preset that lists its segment rows. `dsc.presets.make('Circular Truss', name,
  values, *, segments=[{'row': '<segment row id>', 'count': n}, ...])` builds one
  (values = circle-level fields: model, itemCode, outerDiameter, circleSegments, ...);
  a set's preset dict carries `segments`, and `dsc.presets.save(set, folder,
  library='staging', id='<key>')` stores it under a stable row id like any preset.
  `dsc.ops.rigging.place_circle_set(set=None, centre=(0, 0), elevation=0, *,
  rotation=0, insert_connections=False, pieces=None, canvas=None)` places the whole
  ring: one ordinary Circular Truss per segment (bound to its segment's asset), every
  joint face-joined by the joining rule (couplers recorded), the closing joint of a
  full circle joined too. Returns the pieces. `pieces=[preset, ...]` places explicit
  pieces without a library (not together with a set). A malformed segment entry
  refuses the whole set; `place_circular_truss(preset=<set>)` raises ValueError.
- Truss Accessory: new rigging type for base plates, sleeve blocks, gates, adapters,
  couplers, spacers, pins, hinge parts, dollies and other parts (`accessoryKind`, plus
  `plateSize`, `bodyLength` and `ways`; `overallDimensions` sizes a dolly / other box).
  `dsc.ops.rigging.place_truss_accessory(at, kind=None, plate=None, length=None,
  size=None, ways=None, elevation=0, connect=True, join_face=0, *, rotation=0,
  preset=None, canvas=None)` places one, free or butted onto the nearest free truss
  face (a tower's bottom / top face included) by the joining rule. `member_info` adds
  `accessory`, `accessory_kind` and `faces` [{index, face, direction}]; a run
  (`runs`, `run_length`, `span=True`) passes through an inline coupler / spacer /
  adapter. A Truss
  Accessory preset works with `dsc.presets` like any truss type. A joint's coupler is
  still joint data (`member_info()['couplers']`); a coupler accessory is a separate
  placed part. (Reference and stubs need regenerating with `gen_docs.py`.)
- Truss library fields: `dsc.ops.rigging.set_member(member, *, finish=None,
  wrapped=None)` sets a placed truss piece's per-copy options as Object Info does.
  `finish` picks one of the piece's asset finishes (`finishes`, a JSON list of
  `{name, model, partNumber, itemCode, weight}`; '' = the first) and the piece's
  `model` / `partNumber` / `itemCode` / `selfWeight` become that finish's (also on
  placement and `dsc.presets.apply`); an unknown name raises `ValueError`. `wrapped=True`
  draws the piece wrapped: a closed sleeve over its section along its whole path, no
  lacing, a filled plan. `member_info` adds `wrapped` and `product` {manufacturer,
  series, model, part_number, item_code, finish, finishes}. Every truss type gains
  `itemCode`, `overallDimensions` (mm list), `finish`, `finishes` and `wrapped`; the
  shape list gains 'Single Tube'; Truss Corner gains `blockSize` (box-corner block
  `[x, y, z]` mm, one value = a cube); Circular Truss gains `circleSegments`,
  `outerDiameter`, `innerDiameter` and `nominalDiameter` (data only). Setting `finish`
  through `obj.finish = ...` / `ObjSet.set` also derives the identity, and a truss
  saved before this release gains `wrapped` when opened (or on `set_member`).
  `dsc.presets` now sets list fields (`fields()` kind 'list', e.g. `nodeLengths`,
  `blockSize`, a list of numbers in the field's unit) and takes a list / dict for a free
  JSON text field (`finishes`, `connectionPoints`); `presets.of` captures list fields.
  (Reference and stubs need regenerating with `gen_docs.py`.)
- Truss joining rule: a truss preset's `connectionPoints` (one per end / junction leg,
  each with an end type Male / Female / Genderless, a connection family and a list of
  compatible families) now decide which ends may butt-join - male to female or
  genderless to genderless, with matching or listed-compatible families; a piece with
  no stated points joins anything. `place_truss`, `place_truss_between` and
  `place_circular_truss` place the piece reversed (the arc turns the other way) when
  only its other end mates, and raise `ValueError` with the reason when neither does;
  `place_truss_corner` / `place_truss_hinge` join only a leg that mates and raise
  `ValueError` otherwise. `dsc.snap.connection_faces` / `truss_face` / `member_end`
  face dicts add `end_type`, `family` and `coupler`. A point may name a loose
  coupler (name, part number, the end type it presents fitted): ends that only mate
  through it are joined with the coupler recorded on the joint (`member_info`
  gains `couplers`, index-aligned with `connected`; the face dict's `coupler`), and it
  is removed when the joint is broken; a direct fit is always preferred. The points
  are asset-only (a library edit updates every placed copy), and a library piece's
  stored point positions are used as its faces. Every truss type also gains a
  `lengthBasis` field ('Pin to Pin' / 'End to End' / 'Without Connectors').
  The auto-snap of `place_truss` / `place_circular_truss` / `place_truss_corner` /
  `place_truss_hinge` skips faces the piece cannot mate with (as the tools do), and
  `dsc.snap.truss_face` takes an optional `preset=` to apply the same filter. A
  library piece with stored point positions keeps its length in
  `place_truss_between` and links only the ends that meet. Schedules gain a numeric
  `@couplerCount` column beside `@couplers`.
- Truss corners and hinges from scripts (869fmtkaw):
  `dsc.ops.rigging.place_truss_corner(at, legs=None, angle=None, leg_length=None,
  leg_lengths=None, style=None, elevation=0, connect=True, join_leg=0,
  insert_connections=False, *, rotation=0, preset=None, canvas=None)` places a 2..6-way
  corner / T / cross / box corner block (legs = a count or directions such as
  `[0, 90, 'up']`); `dsc.ops.rigging.place_truss_hinge(at, angle=None, axis=None,
  lengths=None, ...)` places a two-part hinge. Both join a truss end face under `at` by
  `join_leg` and are the same commits the Truss Corner / Truss Hinge tools make.
  `member_info` adds `junction`, `legs` (per leg face), `hinge` / `hinge_angle`, and
  `connected` lists one entry per leg. A straight truss placed with connect=True onto a
  corner's up/down leg now stands upright on it.
- Annotation callouts from scripts / MCP (869fk1wr2): `dsc.ops.paperwork.annotation(text,
  at, *, target=None, shape=None, text_height=None, box_size=None, text_color, fill_color,
  border_color, font, leader_shape, leader_end, leader_color, canvas=None)` places the same
  Annotation the tool makes (text only / box / bubble / arrow callout with a leader to
  `target`), on the design canvas or a sheet (`canvas=`). Multi-line text via `\n`; the box
  fits the text unless `box_size` is given. `dsc.ops.paperwork.edit_annotation(note, ...)`
  edits text, position, leader target, shape and styling in one call; `obj['Text']`,
  `['BoxWidth']`, `['LeaderShape']`... also work. Fix: editing an annotation's Text /
  box size now regenerates its box and text even with no canvas showing it (duplicates
  of an off-screen sheet's note used to keep the source text).
- Native soft goods from scripts (869fjhcr6): `dsc.ops.rigging.place_soft_goods(start,
  end, drop=4000, fullness=50, *, start_on=None, end_on=None, snap=True)` places a
  drape / leg / border through the same code as the Soft Goods tool (so it carries
  width, drop and fullness, schedules as a drape and renders like a tool-made one).
  Each end can hang from a truss/pipe chord, `(member, offset_mm)` or a free hoist;
  `snap=True` hangs ends near a chord like the tool. Edit with `obj['GoodsWidth']`,
  `obj['Drop']`, `obj['Fullness']`. One undo step.
- Group / ungroup from scripts (869fjhcr9): `doc.group(objects, name=None)` (same as
  `dsc.ops.group`), `group.ungroup()` / `dsc.ops.ungroup(groups)` (returns the freed
  members; a nested group's members land in the enclosing group, world placement
  kept) and `group.add(objects)` / `dsc.ops.add_to_group(group, objects)`. Members
  must share a parent group and canvas (model space or one sheet); locked objects
  and composites are refused. Each call is one undo step.
- The example scripts and the Python tool plugins (Line, Circle, Text, Truss,
  Hoist, Hello) moved to the public MIT-licensed repo
  https://github.com/Ben-Garcia-Data/dsc-drafter-scripts-and-tooling
  (installed copies still sit under `scripting-docs/examples` and `tools`). The
  tools keep the pointer position in `self.hover`, not `self.cursor`, which hid
  the `cursor()` hook.
- Scripted tools (`dsc.Tool`) feel like the built-in ones:
  - New `drawing_anchor()` hook: return the point the pending gesture
    radiates from (e.g. the first click) and the host draws axis guides from
    it, applies the arrow-key axis lock through it and marks it.
  - New `draws_on_work_plane` attribute (default True for surface '3d' /
    'both'): the 3D view feeds the tool work-plane points, so a drawing tool
    draws in 3D as the built-in ones do.
  - Faster: the preview is re-drawn once per event (a `self.refresh()` inside
    a handler no longer doubles it), and `dsc.snap.*` / rigging calls reuse
    one cached rig-member index instead of rescanning the drawing per call.
  - New `on_key_release(e)` handler (auto-repeat filtered), so a modifier
    preview such as Circle's Shift-constrain drops the moment the key is
    released.
  - New `placement_hover` attribute: a single-click placement tool gets
    `on_move` in the 3D view before the first click (preview follows the cursor).
  - Scripted tools now have their own toolbox identity, so a Python tool that
    reuses a built-in icon no longer takes over the built-in tool's slot.
  - Line, Circle, Text and Truss examples implement `drawing_anchor()`; Hoist
    and Truss now work in the 3D view (`surface = "both"`, `placement_hover`).
- File import from scripts:
  - `doc.import_file(path, options=...)` now imports **immediately** and returns
    the created objects as an `ObjectSet`; it raises if the file can't be
    imported. The import is its own undo step (work before it is committed
    first, and it stays if the script later raises); it can't run inside
    `with doc.transaction()`. `interactive=True` still shows the Import dialog
    after the script and returns None.
  - `doc.import_options(path)` lists the options `import_file` accepts (key,
    label, kind, default, choices) without importing anything.
- File export from scripts (no dialogs, synchronous, results returned):
  - `doc.export_dxf(path, units='mm')` - the design to DXF (File > Export > DXF).
  - `doc.export_mvr(path, objects=None, visible_only=True, include_scenery=True)`
    - the design to an MVR scene. Both return `{'path', 'counts', 'warnings',
    'notes'}` and raise on failure.
  - `doc.export_model(path, format='glb', selection_only=False, visible_only=True,
    layers=None, departments=None, classes=None, object_types=None,
    group_by=None)` - the 3D model to a binary glTF 2.0 (.glb), each object a
    node with its base material colour (File > Export > 3D Model). The four name
    lists restrict the export to those categories (None = all); an unknown
    layer/department/class name just matches nothing, but an unknown
    `object_types` entry raises `ValueError` (with a did-you-mean), since type
    names are a fixed, known set, not document data (869fmd2xa); `group_by='layer'`
    nests nodes under a parent node per design layer. Returns `{'path', 'counts':
    {'objects','meshes','triangles','materials'}, 'warnings', 'notes'}`.
  - `Sheet.export_image(path, width=1920, height=None, background='white',
    quality=90)` - a sheet as PNG / JPEG.
  - `doc.export_sheets(format='png' | 'jpg', width=..., background=...,
    quality=...)` - every sheet as an image (PDF as before).
  - A long import / export no longer counts against the run's time budget.

- Input validation hardening (869fc8y1r) — bad input now raises at the call
  instead of silently poisoning the drawing or hanging the app:
  - Non-finite numbers (NaN / infinity) are rejected centrally in every
    coordinate, delta, angle, rotation, scale, dimension, size and attribute
    write (one NaN object used to break 2D framing).
  - Count / size caps: `place_fixtures_along(count=...)` and `array(count=...)`
    cap at 100000; `place_run` caps its piece count; stage-deck and truss
    dimensions must be `> 0` and `<= 1 000 000 mm` (and the stage leg loop is
    bounded so no size can spin forever).
  - DMX: `patch()` requires `universe >= 1` / `address` 1..512;
    `number_channels` / `renumber_units` require `start >= 1` and no longer
    overflow to negative numbers.
  - File actions validate the path first: `save_as` needs an existing folder and
    a `.DSC` name; `open` / `import_file` need an existing file; a NUL or an
    over-long path raises (`OSError` / `ValueError`).
  - `create_viewport` accepts only a closed 2D shape (or a box) as the crop and
    never deletes a non-shape via `delete_crop`.
  - `objects(type=...)` and schedule `type=` accept both the `"LightingDevice"`
    and `"Lighting Device"` spellings and raise on an unknown type; unknown `dsc`
    members and object attributes raise with a "did you mean" suggestion.

- More scripting additions (869f9r5dm):
  - `dsc.doc().objects(type=..., name='glob*')` — a case-insensitive glob on the
    object label that COMBINES with the type / layer / class / canvas filters
    (`doc.objects(type='SceneObject3D', name='Box Corner*')`).
  - `dsc.ops.draw.text(..., size_mm=)` — set a text's drawn height in mm directly
    (the FontSize attribute is in drawing-scale points on the model canvas).
  - `dsc` is now pre-imported into every run — no explicit `import dsc` needed
    (the first MCP `run_python` call used to fail on it).
  - `dsc.ops.group(objects, name)` — group two or more objects under a new
    `dsc.Group` at their centroid (the Group tool / Ctrl+G).
  - `dsc.Object.rotate3d(axis, degrees, about=(x, y, z))` — rotate in 3D about any
    axis and point, updating both Rotation and Location; documented Euler order
    (Z-Y-X) in `conventions.md`.
  - `dsc.Object.bounds3d` (world) and `.mesh_bounds` (authored/local) — a 3D box
    dict `{min, max, size, center}` mm; plus `.mesh_center` and `.pivot`. Imported
    models record their local bounds at import so these work headlessly. The
    importer's centre-on-drop-point / axis-mapping conventions are in
    `conventions.md`.
  - `dsc.ops.paperwork.create_viewport(..., view='iso'|'front'|..., target=)` makes
    a 3D viewport (camera pose + framing distance + CameraRevision bump), not just a
    plan view.
  - New `dsc.Viewport` type (returned by create_viewport): `vp.frame_size = (w, h)`
    mm resizes the paper frame; `vp.set_layer_visibility` / `set_class_visibility` /
    `set_department_visibility` take the same `{name: 'visible'|'grey'|'hidden'}`
    dict as `create_viewport(layers=...)`.
  - 3D paper-viewport capture fixes (`Viewport3DSource::capture`): per-viewport
    layer/class/department visibility now reaches imported mesh models in the SAME
    capture (was one behind), and capture mode is applied before the bake/grab so
    the first capture is no longer grey with view-cube chrome.
  - `dsc.Sheet.duplicate(name)` — copy a sheet with its page setup, title block and
    all viewports / texts / shapes.
  - `dsc.ops.paperwork.assign_title_block(...)` now RETURNS the sheet's title block
    instance (a `dsc.TitleBlock`); `TitleBlock.refresh()` rebuilds it after editing
    its parts or the project fields (no unassign/reassign dance).
  - New `dsc.Layout` (`layout.part(name)`, `layout.slots`) and `dsc.TitleBlockPart`
    (`part.texts`, `part.name`) — reach a title-block part's editable Text objects
    without searching by content.
  - `dsc.Document.import_file(path, options=..., interactive=False)` — imports with
    NO review dialog by default, so it never leaves a modal dialog blocking later
    calls; `options` overrides importer defaults. It runs after the script (an
    importer owns its transaction), so it does not return objects — find them by
    `o.source_file == path`.
  - `dsc.Object.source_file` — the path an object was imported from (set by
    import_file / File > Import; None for objects made in the app).
  - `dsc.app.wait_idle()`, `dsc.Viewport.render()` and `dsc.Sheet.render(wait=True)`
    finish pending viewport renders synchronously, so a following screenshot / read
    isn't caught mid-render. A sheet screenshot now also forces a synchronous render
    (3D viewports included), so an off-screen sheet capture no longer sits on
    "Rendering…".
  - MCP `screenshot` gains `objects=[id, ...]` — frame the given objects directly,
    independent of the canvas selection (fixes doc.select() + frame='selection' not
    lining up).
- Scripting additions (869f999da):
  - PDF export with no dialog: `dsc.Sheet.export_pdf(path, dpi=300)` and
    `dsc.Document.export_sheets(directory, format='pdf', dpi=300)` reuse the
    File > Export > PDF render path (print-mode title blocks). GUI-host only.
  - `dsc.Object.material_color` — a plain solid colour override for an object's 3D
    mesh in the 3D viewport (a SceneObject3D, a push/pull solid or an imported
    model); '#RRGGBB' / '#AARRGGBB' / int / (r,g,b[,a]), None = unset. Not a full
    material model (roughness/textures are a separate decision); the native balsam
    PBR channel keeps its authored glTF materials.
  - `dsc.Object.emitted_color` — a fixture's emitted light colour as RGB, stored as
    CIE xyY in the MVR colour slot (mvrColorXyY) so it round-trips through MVR.
    NOTE: the 3D viewport does not yet render emitted light (beams), so today this
    drives MVR interchange, not the live render.
- API consistency pass (869f8jen4): `move(...)` now moves BY a delta and accepts
  either `move(dx, dy[, dz])` or `move((dx, dy[, dz]))` on `Object`, `ObjectSet`
  and `dsc.ops.transform`. New `move_to(...)` moves TO an absolute point — an
  object's origin, or (for a set / `dsc.ops.transform`) the centre of the members'
  world origins. `doc.objects()` still returns every canvas by default and takes a
  new `canvas=` filter (`doc.model_space`, a sheet, or a sheet name). Simple fixed
  collections stay properties (`doc.sheets` / `layers` / `classes` / `selection`);
  parameterised lookups stay methods — see `conventions.md`.
- `Document.add_department(name)` creates a department; assign it with
  `obj["Department"] = dept`, list them with `doc.objects(type="Department")`.
- Lighting operations: `dsc.ops.lighting.place_fixture` (native library fixture,
  optionally hung on a chord — GUI-host only), `dsc.ops.lighting.patch` /
  `number_channels` / `renumber_units` (DMX universe/address, console channel and
  unit numbering, with an optional route/axis `sort`) and `dsc.ops.lighting.fixtures`.
- Staging operations: `dsc.ops.staging.place_deck` — a stage deck composite,
  the same commit the Stage Deck tool makes.
- Transform operations: `dsc.ops.transform.move` / `rotate` / `scale` / `mirror` /
  `duplicate` / `array` — operate on an object set in one undo step, through the
  same headless layer the Move / Rotate / Scale / Mirror tools commit.
- Align & distribute: `dsc.ops.align.align` (edges / centres per axis) and
  `dsc.ops.align.distribute` (equal spacing / centres) — the same layout the
  Align & Distribute panel computes.
- Dimension operations: `dsc.ops.dimension.linear` / `aligned` / `radius` — the
  same headless layer the built-in Linear / Aligned / Radius dimension tools
  commit through.
- Boolean + push/pull operations: `dsc.ops.boolean.combine` (2D shape
  union/difference/intersection) and `combine_solids` (3D solid CSG), plus
  `dsc.ops.pushpull.extrude` (extrude a closed 2D shape into a solid) — the same
  headless layer the Boolean 2D / Boolean 3D / Push-Pull tools commit through.
- Rigging operations: `dsc.ops.rigging.place_truss` / `place_hoist` / `hang` —
  the same headless layer the built-in Truss and Hoist tools commit through.
- Snap search: `dsc.snap.chord`, `dsc.snap.connection_faces`, `dsc.snap.truss_face`.
- `dsc.library.search` (GUI-host only; raises in a headless run).
- Interactive script tools: `dsc.Tool` base class (subclass + override
  `on_press` / `on_move` / `on_release` / `on_double_click` / `on_key` /
  `on_cancel`, `preview()`, `on_typed()`, `warning_for_view()`, `self.fail()`,
  `self.refresh()`), `dsc.ToolEvent`, `dsc.Preview`, `dsc.NumberOption`,
  `dsc.BoolOption`, `dsc.InsertionMode`, and `dsc.register_tool` /
  `dsc.unregister_tool` / `dsc.tools()`. A registered tool joins the toolbox and
  behaves like a built-in tool; points arrive snapped in mm.
- `dsc.Tool` now exposes live host state as read-only properties: `self.mode`
  (active insertion-mode index), `self.typed_active` and `self.typed_text` (the
  host-owned typed-entry buffer) — read them in `on_press` / `preview` to branch
  by mode or echo what is being typed.
- Example plugins: `examples/plugins/line_tool` (full-parity Line: two-click +
  click-drag, length/bearing readout, typed length,angle) and
  `examples/plugins/circle_tool` (Circle/Ellipse: Centre / Corner / Axis Ends
  modes, Shift circle constraint, typed R / W,H / axis entry).
- `dsc.Tool` additions for the rigging proof tools: `self.option(key)` (length
  options read back in mm), `self.mode_name` (property, beside `self.mode`), and the
  `chord_side` class attribute (`'bottom'` to hang, `'top'` to lift — a hoist).
- `dsc.ui.pick_library_item(type)` — open the app's library picker (v1: the
  generic-truss profile picker) and return the chosen row, with a `profile`
  dict (mm) for a picked truss. GUI-host only; raises in a headless run.
- Example plugins: `examples/plugins/truss_tool` and `examples/plugins/hoist_tool`
  — the Truss and Hoist tools rebuilt on `dsc.Tool` + `dsc.ops.rigging`.
- `dsc.ui` submodule (GUI-host capabilities): `dsc.ui.edit_text(obj)` opens the
  inline text editor on a text object, the same editor the built-in Text tool
  opens after placement. GUI-only; raises in a headless run.
- Example plugin: `examples/plugins/text_tool` (full-parity Text: click or drag a
  box, typed W,H entry, zoom warning, then `dsc.ui.edit_text` hand-off).
- Circular truss from scripts (869fmtkaw): `dsc.ops.rigging.place_circular_truss(at,
  radius=None, arc_angle=None, elevation=0, connect=True, insert_connections=False, *,
  rotation=0, preset=None, canvas=None)` places a curved truss arc (radius mm to the
  centreline, arc_angle degrees 1..360) through the same op as the Circular Truss tool;
  with connect=True its start face joins a free truss face under `at`. Straight truss
  joins its end faces like any other truss. `member_info` now reports `curved`, and for
  an arc `radius` / `arc_angle` with start/end at its end faces. Every truss type gains
  `connectionSystem`, `compatibleSystems`, `partNumber` and `braceDiameter` (mm, 0 =
  the default 0.55 x chord diameter) preset fields (869fmtkau).
- `dsc.presets.save(preset, folder, *, library='user', id=None)`: `library='staging'`
  writes the dev staging catalog (developer licence + a mounted catalog, else
  RuntimeError); `id='<key>'` saves under the stable row id `authored-<key>` (style
  id `<key>`; keys are lowercase, other input is lowercased), so a re-run updates
  the same row. On update a non-empty folder moves a staging row; a User Library
  row keeps its folder.
- `dsc.presets.delete(id, *, library='user')` removes one preset row (also one
  saved earlier in the same script — both run after it, in call order);
  `dsc.presets.list(..., *, library=None)` filters to one library.
- `place_circular_truss` gains `flip=False` (keyword): a joined arc turns right in
  plan as it leaves the host; `flip=True` joins its other end so it turns left (no
  effect on a free arc - use `rotation`). It snaps only onto horizontal faces, refuses
  a radius whose inner chord would reach the arc's centre (ValueError), and
  `insert_connections=True` now face-links an arc end that meets another truss's free
  end face (869fmtkaw).

## 0.2.0
- Object model: `dsc.doc()`, `Document` (objects, selection, layers, classes,
  sheets, transaction, save, import_file), `Object` + `Line` / `Circle` / `Text` /
  `Group` / `Layer` / `Class`, `ObjectSet` bulk operations, `dsc.ObjectGone`,
  `dsc.ReadOnlyError`, `dsc.app`, `dsc.ops.draw`, `dsc.object_types()`.
- `add_line` / `count` (Scripting 0 spike) are deprecated.

## 0.1.0
- Embedded runtime, scripts folder, plugins (`plugin.json`, `register()` /
  `unregister()`), `dsc.register_command`, `dsc.scripts_dir()`.