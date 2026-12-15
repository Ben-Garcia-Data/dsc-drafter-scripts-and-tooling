# dsc.ops.staging

Staging: place stage decks and Custom Stage Pieces through the same layer the staging tools commit.

## `place_deck(at: object, width: float = 2000.0, depth: float = 1000.0, height: float = 600.0, label: str = '', *, canvas: object = None) -> object`

Place a stage deck centred on plan point at=(x, y) mm. width/depth/height
are mm (deck top above the floor). A standard deck is always rectangular;
any other outline is a Custom Stage Piece (place_stage_piece). The deck is a
StageObject composite (filled 2D plan + 3D solid). One undo step. Returns
the deck.
Example: dsc.ops.staging.place_deck((0, 0), width=4000, depth=2000)

## `place_stage_piece(points: object, height: float = 600.0, leg_spacing: float = 1200.0, railing_height: float = 1100.0, legs: bool = True, facade: bool = False, label: str = '', *, canvas: object = None) -> object`

Place a Custom Stage Piece from a closed plan polygon. `points` is a list of
(x, y) mm corners (plan Y up), implicitly closed — don't repeat the first
point. The outline is stored as the stage's footprint, so round / angled
stages that a parametric deck can't make are one call. height is the deck top
above the floor, leg_spacing the max leg pitch, railing_height the rail height
(all mm); legs/facade toggle the substructure. The stage is a StageObject
composite (filled 2D plan + 3D solid), the SAME commit the Custom Stage Piece
tool makes. One undo step. Returns the stage.
Example: dsc.ops.staging.place_stage_piece([(0,0),(4000,0),(4000,2000),(0,2000)])
