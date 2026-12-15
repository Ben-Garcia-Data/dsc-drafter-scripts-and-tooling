# dsc.app

The running application: active document, status bar, open/new.

## `active_document() -> object`

The document scripts act on, or None.

## `error(message: str) -> None`

Show an error in the status bar.

## `new() -> None`

Start a new, empty document (a new tab) now. The script carries on in it:
objects created after this call land in the new document; what the script
did before it is kept in the previous tab. Call dsc.doc() again afterwards
(a Document fetched earlier still names the old one). Can't be used inside
`with doc.transaction()`. Saves / opens / library exports queued before it run
at this call (on the document they were queued for) and are kept even if the
script later fails; dsc.ui.focus / show_mode calls before it are cancelled.
Raises while something that may open a dialog is queued (an interactive
import, save() of a never-saved drawing, an untitled export's Save As).
Example: dsc.app.new(); dsc.ops.draw.line((0, 0), (1000, 0))

## `open(path: str) -> None`

Open a .DSC file. Runs after the script finishes (or at a later
dsc.app.new(), so the new document ends up the active one), after the
other file actions queued with it - a save() / save_as() queued after
open() still saves the document it was called on, never the opened one.

## `status(message: str) -> None`

Show a message in the status bar.

## `wait_idle() -> None`

Finish any pending viewport / sheet renders and drain the event loop, so a
following screenshot or read sees fully-rendered content rather than a
half-finished 'Rendering…' viewport. A no-op in a headless run.
Example: dsc.app.wait_idle()
