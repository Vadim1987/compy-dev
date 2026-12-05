--- Fade the outer edge toward the background of its row.
local Cue = { }

--- the bands the fade is drawn in
local STEPS = 16

--- @class CueOpts
--- @field edge 'top'|'bottom'
--- @field y number --- the top of the edge row
--- @field h number --- the edge row's height
--- @field theme CueColors
--- @field paint { x: number, w: number, color: RGB }[] --- the
--- edge row's background, piece by piece

--- @param o CueOpts
function Cue.draw(o)
  local gfx = love.graphics
  local t = o.theme
  gfx.push('all')
  local sh = o.h / STEPS
  for i = 0, STEPS - 1 do
    local alpha = t.fade * (1 - (i + .5) / STEPS)
    local top = o.y + i * sh
    if o.edge == 'bottom' then
      top = o.y + o.h - (i + 1) * sh
    end
    for _, p in ipairs(o.paint) do
      local c = p.color
      -- Keep the gradient visible even over an empty row. Move its
      -- outer color slightly toward the opposite end of the light scale.
      local dark = .299 * c[1] + .587 * c[2] + .114 * c[3] < .5
      local lift = dark and .16 or 0
      gfx.setColor(.84 * c[1] + lift, .84 * c[2] + lift,
        .84 * c[3] + lift, alpha)
      gfx.rectangle('fill', p.x, top, p.w, sh)
    end
  end
  gfx.pop()
end

return Cue
