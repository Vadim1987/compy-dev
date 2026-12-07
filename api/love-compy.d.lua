---@meta

-- api: {"checks": ["love.graphics.set-background-color"]}
---Set the program background. It starts gray. At the prompt you can change the
---background under marks you have already drawn. Each time `love.draw` runs,
---the canvas starts filled with the background color. A change inside
---`love.draw` sets the color for the next frame. Transparent pixels in a frame
---show the fixed gray underneath, including after a pause or stop.
---Also available as `gfx.setBackgroundColor`.
---@param ... any Red, green, blue and optional alpha (0 to 1), or an RGBA table.
function love.graphics.setBackgroundColor(...) end

-- api: {"checks": ["love.graphics.reset"]}
---Reset the graphics state, reselect the program canvas as the drawing
---target and restore its default gray background. Also available as `gfx.reset`.
function love.graphics.reset() end
