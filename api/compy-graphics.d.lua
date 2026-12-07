---@meta

---@alias Shape2DCommand
---| { [1]: "M", [2]: number, [3]: number } # Move to x, y.
---| { [1]: "L", [2]: number, [3]: number } # Draw a line to x, y.
---| { [1]: "C", [2]: number, [3]: number, [4]: number, [5]: number, [6]: number, [7]: number } # Cubic curve with two control points and an end point.
---| { [1]: "Z" } # Close the outline.

compy.graphics = {}
compy.graphics.shape2d = {}

-- api: {"checks": ["graphics.shape2d.concave-fill"], "failures": [{"id": "triangulation-failed", "condition": "LÖVE cannot triangulate the flattened outline.", "channel": "raises", "checks": ["graphics.shape2d.concave-fill.triangulation-failed"]}]}
---Fill a simple concave outline with the current drawing color. A path
---whose flattened outline has fewer than three points draws nothing. If
---triangulation fails, the call raises the error from love.math.triangulate.
---@param path Shape2DCommand[]
function compy.graphics.shape2d.concave_fill(path) end
