# Example .DSC files

Small, real files saved by DSC Drafter. Open them read-only with any SQLite tool
to see the structures described in [../SPECIFICATION.md](../SPECIFICATION.md).

| File | Shows |
|---|---|
| `extruded-shapes.DSC` | A current-format model:<br>• a model container (`GeneralSceneDescription`, `PaperSetup` = nil)<br>• one layer, class and department<br>• a rectangle and a circle, each pushed/pulled into a solid. Each solid is a `ComputedGeometryObject` that links its 2D source (`Object2D`) and its `SceneObject3D` (`Object3D`). The 3D mesh soups are derived, so they are not saved (§9).<br>Also carries `stroke_link_v`, view-state `metadata` and a short saved undo history. |
| `metric-template.DSC` | The app's metric new-document template:<br>• organisation defaults<br>• `ProjectInfo`<br>• one sheet (`PaperProperties`, mm page size)<br>• a `TitleBlockLayout` whose parts are `Asset` definitions with `ParentAsset` children.<br>It is an older-format file: it has no containers (the app creates them on open, §8.1) and no upgrade markers. Its title-block parts carry unresolved `ParentGroup`/`AttachParent` ids, which readers must tolerate (§5). |

These files are format samples, not templates to copy from. Ids inside them are
real UUIDs. Give anything you derive from them new ids.
