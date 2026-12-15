# dsc.ops.video

Video: place LED walls and projection / display screens, the same commits the video placement tools make.

## `place_led_screen(at: object, rotation: float = 0.0, elevation: float = 0.0, width: float = 0.0, height: float = 0.0, pixel_pitch: float = 0.0, resolution_w: int = 0, resolution_h: int = 0, panels_across: int = 0, panels_high: int = 0, panel_width: float = 0.0, panel_height: float = 0.0, name: str = '', *, preset: object = None, canvas: object = None, shape: str = '', curve_radius: float = 0.0) -> object`

Place an LED video wall centred on plan point at=(x, y) mm, its base at
`elevation` mm, facing +Y turned by rotation (degrees CCW). width/height are
the overall active size, pixel_pitch the centre-to-centre pixel spacing,
panel_width/panel_height one tile — all mm; resolution_w/h and panels_across/
panels_high are pixel / tile counts. A 0 size or count leaves the type default.
shape= is the wall shape ('Flat' or 'Curved'; empty leaves the default Flat) and
the 2D plan is derived from it; curve_radius= (mm) is the bend radius of a curved
wall. preset= (an LED Screen preset) fills the fields first, then every non-zero
keyword wins over it (panels_across=10 beats the preset's own count; a
width/height with no count snaps to whole preset tiles). It is a real LED Screen
equipment object (schedules by type, MVR), not a push/pull box. One undo step.
Returns the screen.
Example: dsc.ops.video.place_led_screen((0, 3000), width=6000, height=3000, pixel_pitch=2.6)

## `place_video_screen(at: object, rotation: float = 0.0, elevation: float = 0.0, width: float = 0.0, height: float = 0.0, aspect: str = '', name: str = '', *, preset: object = None, canvas: object = None) -> object`

Place a projection / display screen centred on plan point at=(x, y) mm, its
base at `elevation` mm, facing +X turned by rotation (degrees CCW).
width/height are the active surface (mm; 0 = type default); aspect is one of
'4:3' / '16:9' / '16:10' / '21:9' (empty = default). preset= (a Video Screen
preset) fills the fields first, then a non-zero width/height or a non-empty
aspect wins over it. One undo step. Returns the screen.
Example: dsc.ops.video.place_video_screen((0, 3000), width=4000, aspect='16:9')
