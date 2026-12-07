---@meta

-- api: {"checks": ["love.graphics.set-background-color"]}
---Set the background shared by the four screen modes. It starts gray.
---Each frame starts by clearing the canvas to this color before `love.draw`.
---Changing the color in `love.draw` sets the next frame's background.
---Painted pixels keep their colors. A full transparent clear of the program
---canvas exposes the chosen background. The terminal keeps its own fixed
---gray overlay. Also available as `gfx.setBackgroundColor`.
---@param ... any Red, green, blue and optional alpha (0 to 1), or an RGBA table.
function love.graphics.setBackgroundColor(...) end

-- api: {"checks": ["love.graphics.reset"]}
---Reset the graphics state, reselect the program canvas as the drawing
---target and restore its default gray background. Also available as `gfx.reset`.
function love.graphics.reset() end
