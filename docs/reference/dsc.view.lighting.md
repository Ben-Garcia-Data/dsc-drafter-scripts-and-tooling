# dsc.view.lighting

The 3D viewport lighting / environment (Environment3D): app-wide view preferences, not document data.

## class `ViewLighting`

The 3D viewport's lighting / environment settings (Environment3D). These are
app-wide VIEW preferences, not document data: writing one does NOT create an
undo step and is not saved in the document — each setter persists the preference
immediately (QSettings), exactly as the viewport's lighting HUD does. Reach it as
dsc.view.lighting. Angles are degrees.
Example: dsc.view.lighting.sun = True; dsc.view.lighting.sun_intensity = 1.5

### `sun`

The directional sun light on/off.


### `ambient`

The ambient (fill) light on/off.


### `ambient_occlusion`

Ambient occlusion on/off (a plain switch — no strength control).


### `sun_azimuth`

Sun azimuth in degrees (rotation about the up axis). Any finite value; it is
wrapped into [0, 360).


### `sun_altitude`

Sun altitude in degrees above the horizon (5..90). An out-of-range or
non-finite value raises.


### `sun_intensity`

Sun brightness multiplier (0..3, default 1). An out-of-range or non-finite
value raises.


### `ambient_brightness`

Base environment brightness (0..1, the ambient term). An out-of-range or
non-finite value raises.

