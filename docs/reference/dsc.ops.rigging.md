# dsc.ops.rigging

Rigging: place truss and hoists through the same layer the Truss / Hoist tools commit.

## `hang(object: object, at: object = None, side: str = 'bottom', lift: bool = True, *, member: object = None, offset: object = None, t: object = None, chord: object = None, span: bool = False) -> bool`

Hang an existing object (fixture, hoist, anything) on a truss/pipe chord.
A fixture's CURRENT mount accessory (the clamp/bracket it already hangs by)
hangs its fixture instead, same as a click on that clamp selects the
fixture; any other accessory (a gel, a spare clamp not actually carrying
the fixture, ...) hangs itself, since it is not the chain.
side is 'bottom' (hang under, the default) or 'top' (rest on / lift by).
Two ways to say where:
  snap (no member) - the chord within snap range of at=(x, y) mm, else of
      the object's own position; lift raises it to the chord's elevation.
      Returns False when no chord is near.
  member=truss - explicit, and MOVES the object there: offset= mm from the
      member's start face, or t= 0..1; span=True measures along the whole
      connected run (see span()). With neither, the object's position (or
      at=) is projected onto the member. chord= picks which chord, counted
      from the left looking along the member/run from its start (0 = left);
      default = the chord nearest the object. A fixture's clamp lands on the
      chord and it then moves with the truss; a hoist keeps its body and
      re-runs its chain. Returns True; raises ValueError when out of range.
Example: dsc.ops.rigging.hang(fixture, member=truss, offset=1500)

## `host_of(object: object) -> object`

What an object hangs on: {object, member, offset mm from the member's start
face, point (x, y, z) mm}, or None when it is not rigged. A fixture's
CURRENT mount accessory (the clamp/bracket it already hangs by) argument
reports its FIXTURE's hang, the same truss a click on the clamp would
report; any other accessory reports its own hang (None unless it is
itself a floating mount with its own hanging Connection).

## `hung_objects(member: object, span: bool = False) -> list`

Everything hanging on a truss/pipe (fixtures, hoists, soft goods), sorted
along it: [{object, member, offset mm, point (x, y, z) mm}]. span=True
covers the whole connected run and measures offset along the run.
Example: [h['object'] for h in dsc.ops.rigging.hung_objects(truss, span=True)]

## `member_info(member: object) -> dict`

Geometry of a truss/pipe (a part of one resolves to it). Returns {member,
kind 'truss'|'pipe', start, end (x, y, z) mm = centre line from face 0 to
face 1, direction, up, length, width, height, chord_diameter mm, shape,
curved (True for a circular truss: start/end are then its end faces and
radius mm / arc_angle degrees are added; it has no direction),
junction (True for a Truss Corner / Truss Hinge: no start/end/direction;
legs [{leg, face (x, y, z), direction, length mm from the node}], hinge,
and hinge_angle degrees for a hinge),
accessory (True for a Truss Accessory: no start/end/direction or chords;
accessory_kind and faces [{index, face (x, y, z), direction}]),
bottom_chords / top_chords [{chord, a, b}] (chord = the index hang() takes,
0 = leftmost looking from start to end), connected [member at start, member
at end] (a junction: one per leg; None = free), couplers (index-aligned with
connected: the loose coupler fitted in that joint {name, part_number,
end_type}, None = free or a direct joint), run_length mm of its whole
connected run, wrapped (True when drawn wrapped, see set_member), product
{manufacturer, series, model, part_number, item_code, finish (the chosen
finish's name, None when the asset lists none), finishes [names]} - the
identity is the chosen finish's}.
Example: info = dsc.ops.rigging.member_info(truss); info['length']

## `place_circle_set(set: object = None, centre: object = (0.0, 0.0), elevation: float = 0.0, *, rotation: float = 0.0, insert_connections: bool = False, pieces: object = None, canvas: object = None) -> list`

Place a whole circle (or partial arc) of Circular Truss from a CIRCLE SET: a
Circular Truss preset whose 'segments' name its segment rows and counts in
ring order (dsc.presets.make(..., segments=[...]); a list()/search row or a
(source, id) pair of a saved set). The segment rows are read from the set's
own library first, then any mounted library. Each piece is an ordinary
Circular Truss placed from its segment preset (bound to that segment's asset,
so a segment edit reaches every ring), with its origin on `centre` (x, y) mm
at `elevation` mm; the first piece starts at `rotation` degrees counter-
clockwise from +X and the rest follow round. Every joint is face-joined by the
truss joining rule (a direct fit, else the coupler an end names - recorded in
member_info()['couplers']); a set sweeping 360 degrees also joins its closing
joint. The pieces must share one radius and sweep <= 360 degrees. A partial
set (a half circle) stays open; insert_connections=True links its open ends to
any truss end they meet, and when its joints only fit (or need fewer couplers)
the other way round it is placed in reverse order. pieces=[preset, ...]
places explicit, already-expanded pieces instead (no library needed); giving
both a set and pieces raises ValueError. Raises ValueError when a segment row
is missing or malformed (the whole set is refused, never a partial ring), the
radii differ, the ring does not close or a joint refuses; RuntimeError without
a library host. A failure part-way round removes the pieces already placed,
even inside an open transaction. place_circular_truss refuses a set preset.
Returns the pieces in placing order.
Example: ring = dsc.ops.rigging.place_circle_set(dsc.presets.list(
             'Circular Truss', 'circle 6m')[0], (0, 0), elevation=6000)

## `place_circular_truss(at: object, radius: object = None, arc_angle: object = None, elevation: float = 0.0, connect: bool = True, insert_connections: bool = False, *, rotation: float = 0.0, flip: bool = False, preset: object = None, canvas: object = None) -> object`

Place a circular (curved) truss arc. radius is mm to the truss centreline
(default 2000, or the preset's), arc_angle the sweep in degrees (1..360,
default 90, or the preset's). Free, the arc's centreline midpoint lands on
at=(x, y) mm at `elevation` mm, bulging toward rotation (degrees counter-
clockwise from +X). With connect=True (the default) it snaps its start face
onto the nearest free horizontal connection face of a truss under `at` and
joins it, so straight truss can continue from its other end. A joined arc
turns right (clockwise in plan) as it leaves the host; flip=True joins its
other end so it turns left (flip has no effect on a free arc - use rotation).
insert_connections=True also face-links any arc end that meets another
truss's free end face. preset= (a Circular Truss
preset from dsc.presets.list) supplies the section, bracing and product
fields. Joining rule (see place_truss): when only the other arc end mates
with the host face, that end joins (the arc turns the other way); ValueError
when neither does. Returns the truss.
Example: arc = dsc.ops.rigging.place_circular_truss((0, 0), radius=3000, arc_angle=180)

## `place_hoist(at: object = None, insert_height: float = 1000.0, attach: bool = True, *, member: object = None, offset: object = None, t: object = None, span: bool = False, rotation: float = 0.0, preset: object = None, canvas: object = None, body: object = None) -> object`

Place a chain hoist. insert_height (mm, default 1000) is the motor body's
world elevation; the chain drops from it to the truss's TOP chord.
Two ways to say where:
  at=(x, y) mm  - snaps to a truss under the point when attach=True, else
                  free-standing (chain to the ground).
  member=truss  - explicit: offset= mm from the member's start face (or t=
                  0..1); span=True measures along its whole connected run.
                  With neither, at= (if given) is projected onto it, else
                  the middle. Raises ValueError when out of range.
body=(x, y) mm puts the motor body there instead of above the chord; the
chain then runs at an angle from the body to the chord point (the Hoist
tool's Chain to Truss mode). ValueError when no truss is addressed.
rotation turns the hoist about its vertical axis (degrees counter-clockwise).
preset= (a Hoist preset - dsc.presets.list('Hoist') / make) sets the model's
fields (capacity, speed, ...); insert height and chain drop still come from
the placement.
Returns the hoist.
Example: dsc.ops.rigging.place_hoist(member=truss, offset=500, insert_height=9000)

## `place_run(start: object, end: object, elevation: float = 0.0, lengths: object = None, shape: str = 'Square', width: float = 300.0, height: float = 300.0, chord_diameter: float = 50.0, name: str = '', *, canvas: object = None) -> list`

Build a straight, face-connected truss run from start=(x, y) to end=(x, y) mm
with its centre line at `elevation` mm. Pieces are standard lengths (4, 3, 2,
1, 0.5 m, longest first, plus a custom make-up piece for any remainder), or
exactly `lengths` (mm, in order; must add up to the run). Profile arguments
as place_truss. Returns the pieces in order from start to end; any of them
addresses the run (span=True).
Example: run = dsc.ops.rigging.place_run((-5000, 4000), (5000, 4000), elevation=7000)

## `place_soft_goods(start: object, end: object, drop: float = 4000.0, fullness: float = 50.0, *, start_on: object = None, end_on: object = None, snap: bool = True, label: str = 'Soft Goods', canvas: object = None, stands_up: object = None) -> object`

Place native soft goods (drape / leg / border) along the plan line start -> end
(mm), through the same code as the Soft Goods tool, so it schedules and
renders like a tool-made one. drop is the hanging height (mm, default 4000);
fullness is the fold waviness 0-100 (default 50). The run width is the
start-end distance (at least 50 mm).
Each end hangs independently. snap=True (default, like the tool) hangs an
end on a truss/pipe chord or free hoist chain end within snap range; or name
the host explicitly: start_on= / end_on= a truss/pipe, a (truss/pipe,
offset_mm) pair (offset from the member's start face), or a free hoist.
A hosted end lands exactly on the host's attach point (start/end XY is
replaced) and the drape's top rides the lower host's elevation; an unhosted
end is free (top at Z 0).
stands_up chooses which way the drop hangs (fabric grows UP off the floor vs.
hangs DOWN from the top): True/False picks it explicitly; the default None
applies the expected convention - stands_up is True (the panel grows up off
the floor) for a free-standing, floor-based piece with no hosted end, and
False (hangs down) once either end is hosted to a truss/pipe/hoist. Also
settable afterwards via the object's HangMode attribute.
Returns the soft goods; edit afterwards via its
attributes: obj['GoodsWidth'], obj['Drop'], obj['Fullness'] (mm, mm, 0-100).
Example: dsc.ops.rigging.place_soft_goods((0, 0), (6000, 0), drop=5000,
    start_on=(truss, 0), end_on=(truss, 6000))

## `place_truss(at: object, length: object = None, elevation: float = 0.0, connect: bool = True, shape: str = 'Square', width: float = 300.0, height: float = 300.0, chord_diameter: float = 50.0, name: str = '', insert_connections: bool = False, *, rotation: float = 0.0, preset: object = None, vertical: bool = False, canvas: object = None) -> object`

Place a straight generic truss at plan point at=(x, y) in mm.
length/width/height/chord_diameter are mm (length defaults to 2000);
shape is a cross-section name ('Square', 'Triangle', ...). With connect=True
(the default) the piece snaps to the nearest free connection face of a truss
under the cursor and butts onto it; otherwise it is standalone at `elevation`
mm, running along +X turned by rotation (degrees counter-clockwise; ignored
when it snaps to a face). insert_connections also clamps to any overlapping
truss. preset= (a Straight Truss preset - a library truss from
dsc.presets.list, or a dsc.presets.make dict) replaces shape/width/height/
chord_diameter/name, and its length is used unless length= is given.
vertical=True stands the piece UPRIGHT on `at` with its base at `elevation`
mm and its top at elevation+length; it is a real upright member (its top
connection face takes a butting head placed with connect=True), rotation
spins it about its vertical axis, and the connect face-snap does not apply.
Joining rule: a preset whose connection points carry end types / families
only joins a face it mates with (male-female or genderless-genderless, a
matching or listed-compatible family); it is placed reversed when only its
other end mates. Ends that mate only once a coupler named by either end is
fitted (e.g. female-female + a male-male coupler) join with that coupler
recorded on the joint (member_info()['couplers']); a direct fit is preferred.
ValueError is raised when nothing fits.
Returns the truss.
Example: tower = dsc.ops.rigging.place_truss((0, 0), length=6000, vertical=True)

## `place_truss_accessory(at: object, kind: object = None, plate: object = None, length: object = None, size: object = None, ways: object = None, elevation: float = 0.0, connect: bool = True, join_face: int = 0, *, rotation: float = 0.0, preset: object = None, canvas: object = None) -> object`

Place a truss accessory: a part that joins truss through its connection
faces. kind is 'Base Plate' (default), 'Gate', 'Sleeve Block', 'Dolly',
'Coupler', 'Spacer', 'Pin', 'Adapter', 'Hinge Part' or 'Other'; it picks the
generated shape and the default faces: a base plate's one face is the top of
its stub (origin = plate underside centre); a sleeve block's are its bottom
and top, then `ways` side faces; a gate's are its side faces; an adapter /
coupler / spacer / hinge part has two, along its X axis; a pin / dolly /
other has none. plate=(length, width, thickness) mm sizes a base plate,
length mm the body along its joining axis, size=(x, y, z) mm the overall box
(a dolly / other, a gate's frame), ways 0..4 the side faces of a gate / sleeve
block. The section it fits comes from preset= (a Truss Accessory preset from
dsc.presets.list, whose stored connection-point poses win), default 300 mm.
With connect=True (the default) face join_face (or the next one that can meet
it) butts onto the nearest free connection face of any truss near `at` - a
tower's bottom / top face included - and joins it by the joining rule (see
place_truss; ValueError when a face could meet it but none mates). Free, the
origin sits on at=(x, y) mm at `elevation` mm, turned by rotation degrees
counter-clockwise; joined to a tower's bottom / top face it takes the tower's
turn, with rotation added. ways=0 = no side faces (unset = 2).
Returns the accessory (member_info reports it).
Example: p = dsc.ops.rigging.place_truss_accessory((0, 0), kind='Base Plate')

## `place_truss_between(start: object, end: object, elevation: float = 0.0, connect: bool = True, insert_connections: bool = False, *, shape: object = None, width: object = None, height: object = None, chord_diameter: object = None, name: str = '', preset: object = None, canvas: object = None) -> object`

Place ONE straight generic truss from start=(x, y) to end=(x, y) mm at
`elevation` mm, in any direction - the Truss tool's Straight-mode commit.
With connect=True (the default) each end lands where a Straight-mode click
would (see dsc.snap.member_end): on a free connection face, which it joins,
or on a member's chord when that is closer. A truss joined to a face is
built at that face's height (the start's, else the end's), not `elevation`;
one landing on a chord butts against it, its bottom chords level with the
host's.
shape/width/height/
chord_diameter/name stamp a cross-section; left out, the Straight Truss
type defaults apply; preset= (a Straight Truss preset) sets them instead.
Joining rule (see place_truss): when the preset's ends do not mate with
the snapped faces but the reversed piece does, it is built reversed;
ValueError when neither does.
Returns the truss. (For a run of stock lengths use
truss_run.)
Example: dsc.ops.rigging.place_truss_between((0, 0), (3000, 3000), elevation=6000)

## `place_truss_corner(at: object, legs: object = None, angle: object = None, leg_length: object = None, leg_lengths: object = None, style: object = None, elevation: float = 0.0, connect: bool = True, join_leg: int = 0, insert_connections: bool = False, *, rotation: float = 0.0, preset: object = None, canvas: object = None) -> object`

Place a truss corner / junction block. Its origin is the node centre and
every leg end is a connection face that straight and circular truss join.
legs= is a count 2..6 (plan legs every `angle` degrees, default 90, then a
down leg, then an up leg: 2 = an L corner, 3 = a T, 4 = a cross, 5/6 add
down/up), or the leg directions - a list or text of degrees counter-
clockwise in plan and 'up' / 'down' (e.g. [0, 90, 'up'] = a 3-way corner).
leg_length mm is each leg's node-centre-to-face length (default 500, or 0
for a box corner: the faces then sit on the block), leg_lengths mm sets
them per leg (the last value repeats). style='Box Corner' builds a solid
box/universal block at the node instead of welded legs. With connect=True
(the default) leg join_leg (or the next leg that can meet it) butts onto the
nearest free connection face of a truss under `at` and joins it; an up/down
leg joins a tower's top/bottom face. Free, the node sits on at=(x, y) mm at
`elevation` mm, turned by rotation degrees counter-clockwise.
insert_connections=True also face-links any other leg that meets a free
truss end. preset= (a Truss Corner preset from dsc.presets.list) supplies
the section and defaults; the keyword overrides win. Joining rule (see
place_truss): only a leg whose end mates with the host face joins (point i
= leg i); ValueError when a leg could meet it but none mates. Returns the corner.
Example: c = dsc.ops.rigging.place_truss_corner((0, 0), legs=[0, 90, 180])

## `place_truss_hinge(at: object, angle: object = None, axis: object = None, lengths: object = None, elevation: float = 0.0, connect: bool = True, join_leg: int = 0, insert_connections: bool = False, *, rotation: float = 0.0, preset: object = None, canvas: object = None) -> object`

Place a truss hinge: two parts meeting at a hinge pin, each ending in a
connection face (face 0 = part A along -X, face 1 = part B). angle is the
opening angle in degrees (0 = straight; positive turns part B counter-
clockwise about a vertical axis, or up about a horizontal one), within
+/- the hinge's maxHingeAngle (default 135; ValueError past it), and the
parts must not collide (a short part at a wide angle raises). axis is 'Vertical' (the default) or 'Horizontal'.
lengths mm = [A, B] hinge-to-face lengths (one value = both; default 500).
connect / join_leg / elevation / rotation / insert_connections / preset as
place_truss_corner (including its joining rule). Returns the hinge.
Example: h = dsc.ops.rigging.place_truss_hinge((0, 0), angle=30)

## `runs(member: object = None) -> list`

Summarise every truss/pipe RUN in the drawing so you needn't recompute run
geometry from primitives. With no argument: one dict per face-connected run;
pass a truss/pipe (or a part of one) to summarise just its run. Built from the
same run model place_run / member_info / hung_objects use. Each run:
  name    - the rigging Position Name of a member, else its label, else ''
  start / end (x, y, z) mm - the run's centre line, first end to last
  trim    - centre-line elevation mm (start z)
  length  - run length mm
  profile - {kind 'truss'|'pipe', shape, width, height, chord_diameter mm}
  pieces  - the members in run order
  hoists  - [{object, id, offset mm along the run, load kg, capacity kg}]
            (load = the run's known load split evenly across its hoists; a
            first-order estimate. load/capacity are None when unknown.)
  hung_objects - [{object, id, name, offset mm, chord (bottom-chord index,
            run order, None if none), weight kg or None}] sorted along the run
  total_load kg (sum of known hung + truss self weights), weight_complete
            (False when a hung object had no weight — total_load is a floor).
Example: [(r['name'], r['length']) for r in dsc.ops.rigging.runs()]

## `set_member(member: object, *, finish: object = None, wrapped: object = None) -> None`

Set a placed truss piece's per-copy options, as Object Info does (undoable with
the run). finish = a name from the piece's asset finish list ('' = the first;
case-insensitive): the piece's model, part number, item code and weight become
that finish's. Raises ValueError for a name not in the list. wrapped = True
draws the piece wrapped (a closed sleeve over its section, no lacing; the plan
fills its outline), False the normal lattice. None leaves a field unchanged.
member_info() reports both.
Example: dsc.ops.rigging.set_member(truss, finish='Black', wrapped=True)

## `span(member: object) -> list`

The face-connected run a truss/pipe belongs to, in order from one free end
to the other: [{member, offset mm (run distance where the piece starts),
length mm, reversed (the run passes it end-to-start)}]. The run distance is
what span=True offsets in hang / place_hoist / place_fixtures_along measure.
Clamp crossings (overhung truss) are a different run.

## `unhang(object: object) -> bool`

Detach an object from the truss/pipe it hangs on. It keeps its world
position (it just stops following the truss). A fixture's CURRENT mount
accessory (the clamp/bracket it already hangs by) argument detaches its
FIXTURE (same as unhang on the fixture itself) rather than only removing
the clamp's own Connection, which would otherwise strand the fixture riding
a floating clamp. Any other accessory, or a mount accessory that is not
actually carrying its fixture (an older document's floating clamp with its
own hanging Connection), unhangs itself. Returns False when it was not
hanging.
Example: dsc.ops.rigging.unhang(fixture)
