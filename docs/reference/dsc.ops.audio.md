# dsc.ops.audio

Audio: place speaker cabinets and flown line arrays, the same commits the Speaker tools make.

## `place_speaker(at: object, rotation: float = 0.0, elevation: float = 0.0, kind: str = 'Point Source', width: float = 600.0, height: float = 400.0, rear_height: float = 0.0, depth: float = 500.0, weight: float = 25.0, name: str = '', *, preset: object = None, canvas: object = None) -> object`

Place a single speaker cabinet centred on plan point at=(x, y) mm, its base at
`elevation` mm, the grille facing +X turned by rotation (degrees CCW). kind is
'Line Array' / 'Subwoofer' / 'Point Source' / 'Flybar'. width/height/depth and
rear_height (mm; rear_height 0 = same as height) are the cabinet box; weight is
kg. preset= (a Speaker preset - dsc.presets.list('Speaker') / make) overrides
the box / acoustic fields after placement. The speaker is a composite (plan
glyph + 3D solid). One undo step. Returns the speaker.
Example: dsc.ops.audio.place_speaker((0, 0), kind='Subwoofer', width=1200)

## `place_speaker_array(at: object, rotation: float = 0.0, trim: float = 0.0, count: int = 8, top_angle: float = 0.0, splays: object = None, kind: str = 'Line Array', name: str = '', width: float = 1000.0, height: float = 350.0, rear_height: float = 0.0, depth: float = 500.0, weight: float = 50.0, *, preset: object = None, canvas: object = None) -> object`

Hang a flown line array with its pickup (flybar top centre) at plan point
at=(x, y) mm and height trim mm, aimed along +X turned by rotation (degrees
CCW). count cabinets hinge at their front edges; top_angle (degrees, positive
= aimed down) tilts the flybar and top box; splays=[deg, ...] is the per-gap
inter-cabinet splay (one per gap; the last repeats). The cabinet box comes from
width/height/depth/rear_height (mm) + weight (kg). preset= (a Speaker Array
preset) overrides the fields after placement. One undo step. Returns the array.
Example: dsc.ops.audio.place_speaker_array((0, 0), trim=8000, count=12, splays=[0,1,2,4])
