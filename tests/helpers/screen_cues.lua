-- Read scroll gradients from a recorded draw.

local K = require("tests.helpers.editor_keys")
local assert = require("luassert")

local C = { }

local function view_cfg()
  return K.cc.view.cfg.view
end

local function theme()
  return view_cfg().colors.editor
end

--- `c` is `rgb` at opacity `a`
local function is(c, rgb, a)
  for i = 1, 3 do
    if math.abs((c[i] or 0) - rgb[i]) >= 0.001 then
      return false
    end
  end
  return math.abs((c[4] or 1) - a) < 0.001
end

--- Identify a gradient from its strongest band and the direction in
--- which subsequent bands fade. A document row can have several colors.
local function cues(texts, fills)
  local gradients, current = {}, nil
  local fade = theme().cue.fade
  for _, f in ipairs(fills) do
    local alpha = f.colour[4] or 1
    if f.h and f.h < view_cfg().fh / 4 and alpha < fade and alpha > 0 then
      if math.abs(alpha - fade * (1 - .5 / 16)) < 1e-6 and
          (not current or current.fades[1].y ~= f.y) then
        current = { fades = {} }
        gradients[#gradients + 1] = current
      end
      if current then current.fades[#current.fades + 1] = f end
    end
  end
  local out = {}
  for _, c in ipairs(gradients) do
    local first, last = c.fades[1], c.fades[#c.fades]
    local edge = first.y < last.y and "top" or "bottom"
    c.y = math.min(first.y, last.y)
    c.edge = edge
    out[edge] = c
  end
  return out
end

local function field_fills(s)
  local out = { }
  for _, e in ipairs(s.field_log) do
    if e.fill then out[#out + 1] = e end
  end
  return out
end

local function view_cues(s)
  return cues(s.texts, s.fills)
end

local function field_cues(s)
  return cues(s.field, field_fills(s))
end

--- Where the document view's first and last rows start
local function view_edges()
  local bv = K.ed.view:get_current_buffer()
  local r, off, fh = bv.content.range, bv.content.offset, view_cfg().fh
  local function y(v) return bv:top() + (v - off - 1) * fh end
  return y(r.start), y(r.fin)
end

--- the colours a fade's bands are in
local function fade_colours(c)
  local seen, out = { }, { }
  for _, f in ipairs(c.fades) do
    local k = string.format("%.3f,%.3f,%.3f", f.colour[1],
      f.colour[2], f.colour[3])
    if not seen[k] then
      seen[k] = true
      out[#out + 1] = { f.colour[1], f.colour[2], f.colour[3] }
    end
  end
  return out
end

local function same_rgb(a, b)
  for i = 1, 3 do
    if math.abs(a[i] - b[i]) >= 0.001 then return false end
  end
  return true
end

--- Check the location, colors, and strength of the edge fade.
local function check(c, edge, y, colours)
  local v = view_cfg()
  assert.is_table(c)
  assert.same(edge, c.edge)
  assert.same(y, c.y)
  assert.is_true(#c.fades >= 16)
  local got = fade_colours(c)
  assert.same(#colours, #got)
  for i, want in ipairs(colours) do
    local hit = false
    local dark = .299 * want[1] + .587 * want[2] + .114 * want[3] < .5
    local lift = dark and .16 or 0
    local tint = {want[1]*.84 + lift, want[2]*.84 + lift, want[3]*.84 + lift}
    for _, g in ipairs(got) do hit = hit or same_rgb(g, tint) end
    assert.is_true(hit, "the fade's colour " .. i)
  end
  --- the bands' opacity, one per band's top: the theme's
  --- strength at the edge, falling band by band to near
  --- nothing at the row's inner side
  local alpha, tops = { }, { }
  local from, to = math.huge, -math.huge
  for _, f in ipairs(c.fades) do
    local a = f.colour[4]
    if alpha[f.y] == nil then tops[#tops + 1] = f.y end
    assert.is_true(alpha[f.y] == nil or alpha[f.y] == a,
      "one opacity across a band")
    alpha[f.y] = a
    from, to = math.min(from, f.y), math.max(to, f.y + f.h)
  end
  assert.is_true(math.abs(from - y) < 1e-6
    and math.abs(to - (y + v.fh)) < 1e-6, "the bands cover the row")
  table.sort(tops)
  if edge == "bottom" then
    -- the bottom edge: the strongest band is the lowest
    local r = { }
    for i = #tops, 1, -1 do r[#r + 1] = tops[i] end
    tops = r
  end
  local fade = theme().cue.fade
  local edge, inner = alpha[tops[1]], alpha[tops[#tops]]
  assert.is_true(fade * (1 - 1 / #tops) < edge and edge <= fade,
    "the theme's strength at the edge: " .. edge)
  assert.is_true(inner < fade / 8,
    "near nothing at the inner side: " .. inner)
  for i = 2, #tops do
    assert.is_true(alpha[tops[i]] < alpha[tops[i - 1]],
      "the fade weakens away from the edge")
  end
end


C.is = is
C.view_cues = view_cues
C.field_cues = field_cues
C.view_edges = view_edges
C.check = check
C.theme = theme
C.view_cfg = view_cfg

return C
