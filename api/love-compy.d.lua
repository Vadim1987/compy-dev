---@meta

-- api: {"checks": ["love.graphics.set-background-color"]}
---Set the program background. It starts gray. In a fresh prompt drawing,
---changing the background preserves your marks. Each `love.draw` starts
---with the canvas filled with the chosen color. Choosing another color
---inside the callback sets up the next frame. A pause or stop keeps the
---frame over fixed gray. Where you erase it with `gfx.clear(0, 0, 0, 0)`,
---that gray shows through. Use `reset()` to start a fresh prompt drawing.
---Also available as `gfx.setBackgroundColor`.
---@param ... any Red, green, blue and optional alpha (0 to 1), or an RGBA table.
function love.graphics.setBackgroundColor(...) end

-- api: {"checks": ["love.graphics.reset"]}
---Reset the graphics state, reselect the program canvas as the drawing
---target and restore its default gray background. Also available as `gfx.reset`.
function love.graphics.reset() end
