local shape = require('util.graphics.shape2d')

scenario('closed-concave-fill', function()
  -- The last segment of an exported path can return to the starting point
  -- before Z. Keep the notch between the two arms of this U transparent.
  local path = {
    { 'M', 2, 2 }, { 'L', 2, 30 }, { 'L', 10, 30 }, { 'L', 10, 10 },
    { 'L', 22, 10 }, { 'L', 22, 30 }, { 'L', 30, 30 }, { 'L', 30, 2 },
    { 'L', 2, 2 }, { 'L', 2, 2 }, { 'Z' },
  }
  local gfx = love.graphics
  local canvas = gfx.newCanvas(32, 32)
  gfx.push('all')
  canvas:renderTo(function()
    gfx.origin()
    gfx.setScissor()
    gfx.clear(0, 0, 0, 0)
    gfx.setColor(1, 1, 1, 1)
    shape.concave_fill(path)
  end)
  gfx.pop()
  local pixels = canvas:newImageData()
  local function alpha(x, y) return select(4, pixels:getPixel(x, y)) end
  assert(alpha(4, 20) == 1 and alpha(26, 20) == 1, 'missing arm')
  assert(alpha(11, 11) == 0, 'filled notch in closed concave path')
  canvas:renderTo(function()
    gfx.clear(0, 0, 0, 0)
    shape.concave_fill({ { 'M', 2, 2 }, { 'L', 5, 5 }, { 'Z' } })
  end)
  assert(select(4, canvas:newImageData():getPixel(3, 3)) == 0,
    'a closed two-point path should draw nothing')
  hm_done()
end)
