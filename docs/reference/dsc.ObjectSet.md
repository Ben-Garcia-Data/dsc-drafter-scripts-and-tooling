# dsc.ObjectSet

Bulk operations over many objects (use these at scale, not Python loops).

## class `ObjectSet`

An ordered set of objects. Bulk calls (set, move, delete) run in C++ — at
100k objects prefer them to a Python loop.

### `ids` (read-only)

The ids, in order.


### `first(self: dsc.ObjectSet) -> object`

The first object that still exists, or None.


### `filter(self: dsc.ObjectSet, predicate: Callable) -> dsc.ObjectSet`

Objects for which predicate(obj) is true.


### `of_type(self: dsc.ObjectSet, type: str) -> dsc.ObjectSet`

Only objects of this type name.


### `get(self: dsc.ObjectSet, attribute: str) -> list`

One value per object (raises if one lacks the attribute).


### `set(self: dsc.ObjectSet, attribute: str, value: object) -> int`

Set one attribute on every object that has it (generated parts, fitted
accessories, placed copies whose asset owns the attribute, such as a
fixture's weight, and objects whose StrokeWidth / StrokeStyle follows their
object type are skipped; raises ReadOnlyError when only such objects had
it). Returns how many were set.


### `move(self: dsc.ObjectSet, dx: object, dy: object = None, dz: object = None) -> int`

Move every object BY a world delta (dx, dy, dz) mm, as the Move tool moves a
selection: an object carried by another member moves once with it, and a hung
fixture's clamp slides along / re-hangs / drops as a drag does (generated
parts, fitted accessories and objects on a locked layer are skipped). Accepts
move(dx, dy[, dz]) or move((dx, dy[, dz])). Returns how many moved. Use
move_to(...) for an absolute point.


### `move_to(self: dsc.ObjectSet, x: object, y: object = None, z: object = None) -> int`

Move the whole set TO an absolute point: translate it rigidly so the centre
of the members' world origins lands at (x, y[, z]) mm (relative layout kept;
z unchanged if omitted; moves and skips like move()).
Accepts move_to(x, y[, z]) or move_to((x, y[, z])). Returns how many moved.


### `delete(self: dsc.ObjectSet) -> int`

Delete every object (one bulk removal; generated parts and fitted
accessories are skipped). Returns how many were removed.


### `select(self: dsc.ObjectSet) -> None`

Make these objects the canvas selection.


### `table(...)`

A compact text table, one row per object (see dsc.table).
Example: print(doc.objects(type='LightingDevice', within=(0, 0, 5000, 5000)).table())

