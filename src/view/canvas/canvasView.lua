require("view.canvas.terminalView")

local class = require("util.class")
local Layout = require("view.layout")
local Cue = require("view.continuationCue")
require("util.view")

local gfx = love.graphics

--- @class CanvasView : ViewBase
CanvasView = class.create(function(cfg)
  return { cfg = cfg }
end)

--- A scrolled view's continuation cue: at the top edge while
--- older kept rows lie above it, at the bottom while newer rows
--- lie below (view/continuationCue.lua, the editor's)
--- @param terminal table
--- @param window ViewRow[]
--- @param top number --- where the output's first row starts
--- @param above boolean
--- @param below boolean
function CanvasView:draw_cues(terminal, window, top, above, below)
  local ch = terminal.char_height
  local edges = { }
  if above then edges[#edges + 1] = { 'top', 1 } end
  if below then edges[#edges + 1] = { 'bottom', #window } end
  for _, e in ipairs(edges) do
    Cue.draw({
      edge = e[1],
      y = top + (e[2] - 1) * ch,
      h = ch,
      theme = self.cfg.colors.editor.cue,
      paint = TerminalView.row_paint(terminal, window[e[2]]),
    })
  end
end

--- Draw the program canvas in the three picture-bearing views. Text has
--- its own ground in text mode and overlays the picture in base and combined.
--- @param terminal table
--- @param canvas love.Canvas --- the program's
--- @param term_canvas love.Canvas
--- @param mode ScreenMode
--- @param output CanvasModel? --- whose view of its rows is
--- drawn: scrolled, or the screen at rest; and whose picture's
--- ground
function CanvasView:draw(
    terminal, canvas, term_canvas, mode,
    output
)
  local cfg = self.cfg
  local test = cfg.drawtest

  --- in the IDE's own state already (View.draw)
  gfx.push('all')
  gfx.setBlendMode('alpha', 'alphamultiply') -- default

  if not test then
    local gray = cfg.colors.terminal.bg
    if mode ~= 'text' and ViewUtils.conditional_draw('show_canvas') then
      -- Transparent canvas pixels expose the chosen canvas background.
      -- A native frame clear already carries that background's alpha.
      gfx.setColor(gray)
      gfx.rectangle('fill', 0, 0, cfg.w, cfg.h)
      if output and output.background and not output.frame_has_ground then
        gfx.setColor(output.background)
        gfx.rectangle('fill', 0, 0, cfg.w, cfg.h)
      end
      gfx.setColor(1, 1, 1, 1)
      gfx.setBlendMode('alpha', 'premultiplied')
      gfx.draw(canvas)
      gfx.setBlendMode('alpha', 'alphamultiply')
    end
    if mode ~= 'view' and ViewUtils.conditional_draw('show_terminal') then
      if mode == 'combined' or mode == 'text'
          and ViewUtils.conditional_draw('show_snapshot') then
        local alpha = mode == 'combined' and cfg.colors.screen.combined.ground or 1
        gfx.setColor(Color.with_alpha(gray, alpha))
        gfx.rectangle('fill', 0, 0, cfg.w, cfg.h)
      end
      local top = Layout(cfg).top
      local window, above, below
      if output then window, above, below = output:window() end
      local plain = mode == 'text' and gray or nil
      TerminalView.draw(terminal, term_canvas, 1, top, window, plain)
      if window then
        self:draw_cues(terminal, window, top, above, below)
      end
    end
    gfx.setBlendMode('alpha', 'alphamultiply') -- default
  else
    gfx.setBlendMode('alpha', 'alphamultiply') -- default
    for i = 0, love.test_grid_y - 1 do
      for j = 0, love.test_grid_x - 1 do
        local off_x = cfg.debugwidth * cfg.fw
        local off_y = cfg.debugheight * cfg.fh
        local dx = j * off_x
        local dy = i * off_y
        gfx.reset()
        gfx.translate(dx, dy)

        local index = (i * love.test_grid_x) + j + 1

        local b = ViewUtils.blendModes[index]
        if b then
          -- gfx.setBlendMode('alpha') -- default
          if ViewUtils.conditional_draw('show_terminal') then
            b.blend()
            TerminalView.draw(terminal, term_canvas)
          end
          gfx.setBlendMode('alpha') -- default
          if ViewUtils.conditional_draw('show_canvas') then
            gfx.draw(canvas)
          end

          gfx.setBlendMode('alpha') -- default
          gfx.setColor(1, 1, 1, 1)
          gfx.setFont(cfg.labelfont)

          -- gfx.print(index .. ' ' .. b.name)
          gfx.print(b.name)
        end
      end
    end
  end

  gfx.pop()
end
