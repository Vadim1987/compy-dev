# Drawing System

The console's text and a program's picture are two records kept apart:
the output (the terminal grid and its kept rows) and the program's
canvas. The screen selects which records to show.

## Two Ways A Program Draws

**Once, or on events.** Code calls `gfx.*` at its top level, in a
handler, or in `love.update`. What it draws stays on the canvas, since
nothing clears the canvas between frames. Example: `src/examples/sine`
plots its curve once and waits for Escape.

**Each frame.** The program defines `love.draw`. The IDE's own
`love.draw` calls it each frame onto the canvas, after clearing the
canvas to the chosen background color and putting
the transform at its origin. This gives native blend modes their destination
pixels. The canvas then holds the last frame drawn.

Either way, every line of program code and every typed line runs with
the canvas bound (`ConsoleController:use_canvas`): top-level code and
typed lines (`run_user_code`), every routed event (`with_canvas_and_errors`
in `controller.lua`), `love.update`, `love.draw` (`draw_program`),
`compy.before_exit` and the serial handlers (`SerialPort:update`). A
field's validator, highlighter and parser are the one exception: they
run while the IDE renders the field into its own canvas. What the code pushed and did not pop is popped when
it returns, raises or is ended, before the target goes back: a push
saves the state it is made in, the program's canvas bound, and one left
behind would bind it again wherever it is popped. A program's `love.graphics.setCanvas()` with no
target binds its canvas, as LÖVE's binds the screen, and its
`getCanvas()` answers `nil` there, and its `reset()` makes its canvas the
target again (`prepare_project_env`). So a program
that draws through a canvas of its own and goes "back to the screen"
lands on its picture.

## The Canvas Record

`CanvasModel.canvas` (`src/model/canvasModel.lua`) is the screen's size.

- A run's start (the run seam, Ctrl+R) clears it, so does `reset()`.
- A stop keeps it: `stop()`, Ctrl+Q, Ctrl+T, an error in top-level code,
  the program's own quit, a project's close. What `before_exit` draws
  stays too.
- A pause keeps it, and the paused frame is the last one drawn: the
  pause takes no screenshot.
- `CanvasModel:clear_canvas` clears the whole canvas whatever scissor or
  colour mask the program left, and puts the caller's state back.
- The record keeps whether the program has drawn since the last clear
  (`is_drawn`) and the background color it chose (`get_background`).
  `gfx.setBackgroundColor` selects that color. A `gfx.pop()` that restores a
  different background updates the choice. `gfx.reset()` reselects the
  program canvas and restores its default gray.
- Before the first `love.draw`, the canvas holds persistent marks over the
  chosen background. A program without a `love.draw` callback keeps using
  these marks.
- Before each `love.draw`, the IDE clears the whole canvas to the current
  background with premultiplied alpha. The callback draws and blends against
  those pixels. A color chosen in the callback applies to the next frame. The
  IDE displays the frame over fixed gray, including through a pause or stop.
  A clear to transparent black, `gfx.clear(0, 0, 0, 0)`, exposes that gray.
  The native premultiplied blend preserves any RGB the program writes,
  including additive color at zero alpha. After a stop, `reset()` starts
  fresh prompt marks over the adjustable background.

## The Screen's Modes

`ScreenModel` (`src/model/screenModel.lua`) holds the mode; every change
of it is one call there.

| Mode | Draws (`CanvasView:draw`) | Status line and field |
| --- | --- | --- |
| `base` | Terminal text over the undimmed canvas. | Shown |
| `view` | The same canvas alone. | No field. A manual switch at the prompt shows a translucent status line for two seconds. |
| `combined` | Terminal text over a 50% opaque layer of terminal gray over the canvas. | Shown |
| `text` | Terminal text on opaque terminal gray. | Shown |

The terminal gray stays fixed when the canvas background changes. The
canvas uses premultiplied alpha.

What sets the mode:

| Event | Mode |
| --- | --- |
| A run starts | `text` |
| A running program's first drawing call to its canvas, unless it already selected a mode | `view` |
| A typed line draws in `text` | `base` |
| A pause (Ctrl+Pause, `pause()` or a handler error) | `combined` after a program drawing call, otherwise `text` |
| `continue()` | The mode saved at the pause |
| Any program exit in the IDE, including natural end and failed launch | The mode before launch |
| Packaged playback finishes | `view` after a natural end that drew, otherwise `text` |
| Ctrl+Q with nothing live, the full picture showing | `text` (`ScreenModel:back`, the way any key goes) |
| A program calls `compy.screen.show(mode)` | The chosen view, including after its first drawing |
| A typed line calls `compy.screen.show(mode)` | The chosen view |
| F12 / Shift+F12 in the console (`ScreenModel:step`) | Next / previous in `base`, `view`, `combined`, `text`, wrapping at either end |
| A key or a button on an idle full picture (`ScreenModel:back`) | `text` |

A drawing call is one of the program's `love.graphics` drawing
functions (`arc`, `circle`, `draw`, `drawInstanced`, `drawLayer`,
`ellipse`, `line`, `points`, `polygon`, `print`, `printf`,
`rectangle`) or a fill or stroke of its `compy.graphics.shape2d`; each
calls `ConsoleController:drew` after it succeeds. Only the program canvas
counts. A handler that has yet to draw leaves the view alone. `clear` erases
and draws nothing. Lua's `print` goes to the output alone. A key that discovers
the run has just ended is consumed and the pre-run view stays.

`compy.graphics.shape2d.concave_fill(path)` fills a simple concave outline
in the current color. The path uses `M`, `L`, `C` and `Z` commands. The
function flattens curves into line segments, splits the outline into
triangles and draws them. A flattened path with fewer than three points
draws nothing. If LÖVE cannot split the outline, the call raises the error
from `love.math.triangulate`.

## The IDE's Draw

`set_love_draw` (`controller.lua`) installs the IDE's `love.draw` for
good: the program's frame onto its canvas (`draw_program`), then
`View.draw`, which draws the screen by its mode in the IDE's own
graphics state (`src/view/ownState.lua`), then a running program's own
input field, over every mode, then the frame-rate overlay.
