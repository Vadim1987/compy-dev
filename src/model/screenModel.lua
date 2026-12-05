local class = require('util.class')

--- A run and its debugger each borrow the console view until exit or continue.
--- @class ScreenModel
--- @field mode ScreenMode
--- @field before_run ScreenMode?
--- @field drew boolean --- this run drew on the program canvas
--- @field paused ScreenMode? --- the mode a pause replaced
--- @field switched boolean --- this run has shown its picture, or
--- chosen its mode
--- @field banner (number|'pending')? --- seconds left on the F12 banner
ScreenModel = class.create(function(mode)
  return {
    mode = mode or 'base',
    drew = false,
    paused = nil,
    switched = false,
    banner = nil,
  }
end)

--- @alias ScreenMode 'base'|'picture'|'combined'|'text'

--- The modes, in the order a key steps through them
ScreenModel.MODES = { 'base', 'picture', 'combined', 'text' }

--- How long F12 into the full picture shows the status line
ScreenModel.BANNER_SECONDS = 2

local valid = { }
for _, m in ipairs(ScreenModel.MODES) do valid[m] = true end

--- @param m any
--- @return boolean
function ScreenModel.is_mode(m)
  return valid[m] == true
end

--- @return ScreenMode
function ScreenModel:get()
  return self.mode
end

--- Show `m`
--- @param m ScreenMode
function ScreenModel:set(m)
  assert(valid[m], 'no such screen mode: ' .. tostring(m))
  if m ~= self.mode then self.banner = nil end
  self.mode = m
end

--- Step forward or backward through MODES, wrapping at either end.
--- @param banner boolean? Start the picture banner unless false.
--- @param direction integer? One step forward (1, default) or back (-1).
function ScreenModel:step(banner, direction)
  local at = 1
  for i, m in ipairs(ScreenModel.MODES) do
    if m == self.mode then at = i end
  end
  local next_at = (at - 1 + (direction or 1)) % #ScreenModel.MODES + 1
  self:set(ScreenModel.MODES[next_at])
  if self.mode == 'picture' and banner ~= false then
    self.banner = 'pending'
  end
end

--- Advance the picture banner's clock by `dt` seconds
--- @param dt number
function ScreenModel:pass_time(dt)
  if type(self.banner) ~= 'number' then return end
  self.banner = self.banner - dt
  if self.banner <= 0 then self.banner = nil end
end

--- Start the banner's clock on the first frame that draws it
function ScreenModel:banner_drawn()
  if self.banner == 'pending' then
    self.banner = ScreenModel.BANNER_SECONDS
  end
end

--- Whether the full picture's timed status line is on show
--- @return boolean
function ScreenModel:banner_shown()
  return self.mode == 'picture' and self.banner ~= nil
end

--- An ordinary console key or button leaves the full picture for text.
function ScreenModel:back()
  if self.mode ~= 'picture' then return end
  self:set('text')
end

--- The program chose `m` (compy.screen.show): it
--- holds against the run's first drawing
--- @param m ScreenMode
function ScreenModel:choose(m)
  self:set(m)
  self.switched = true
end

--- A run starts: its text shows, and its first drawing will
--- bring up its picture
function ScreenModel:run_starts(playback)
  self.before_run = playback and 'text' or self.mode
  self:set('text')
  self.paused = nil
  self.switched = false
  self.drew = false
end

--- A running program drew: the first time in its run, its
--- picture comes up ("When a program starts to draw, switching
--- to the canvas, as it happens now, seems appropriate").
function ScreenModel:program_drew()
  self.drew = true
  if self.switched then return end
  self.switched = true
  if not self.paused then self:set('picture') end
end

--- A typed line drew: the console's text over the picture, so
--- that what was drawn is seen while typing goes on
function ScreenModel:typed_drew()
  if self.mode == 'text' then self:set('base') end
end

--- A pause shows the console; continue() brings back the mode
--- it replaced
function ScreenModel:pause()
  if self.paused == nil then self.paused = self.mode end
  self:set(self.drew and 'combined' or 'text')
end

function ScreenModel:resume()
  self.banner = nil
  if self.paused then self:set(self.paused) end
  self.paused = nil
end

--- Restore the view from before the run, once across repeated teardown.
function ScreenModel:ended()
  if self.before_run then
    self:set(self.before_run)
    self.banner = nil
  end
  self.before_run = nil
  self.drew = false
  self.paused = nil
end
