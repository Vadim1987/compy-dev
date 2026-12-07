local P = require('harmony.probe')
local D = require('harmony.drive')

--- Screen-mode transitions checked against the running IDE and its pixels.

local YELLOW = { 1, .8, .2 }

--- a program that draws once and ends: its natural end is a stop
local DRAWS = [[
love.graphics.setColor(1, .8, .2)
love.graphics.rectangle('fill', 300, 150, 300, 200)
]]

--- the same, live behind the console until it is stopped
local DRAWS_LIVE = DRAWS .. 'function love.update() end\n'

--- a program that draws its own screen and pauses itself
local PAUSES = [[
local start, paused = love.timer.getTime(), false

function love.update()
  if love.timer.getTime() - start > 0.3 and not paused then
    paused = true
    pause('look here')
  end
end

function love.draw()
  love.graphics.setColor(1, .8, .2)
  love.graphics.rectangle('fill', 300, 150, 300, 200)
end
]]

--- the screen's mode
local function mode()
  return P.cc().model.screen:get()
end

--- the colour most pixels of the picture's rectangle have
local function at_picture(img)
  return (P.colors(img, 400, 200, 100, 100))
end

--- a project holding `text` as its main.lua, open, the output
--- emptied, and the screen as it shows then
local function project(wait, name, text)
  D.enter(wait, string.format('project(%q)', name))
  P.put(name, 'main.lua', text)
  D.key(wait, 'escape')
  D.key(wait, 'C-l')
  wait(.2)
  return P.capture(wait)
end

scenario('four-view-layers', function(wait)
  project(wait, 'h-screen-layers', '')
  D.enter(wait, 'reset()')
  D.enter(wait, 'compy.screen.show("base")')
  local gray = P.cc().cfg.view.colors.terminal.bg
  -- Compare the same blank patch with the real console in every mode.
  local function expect(expected)
    local actual = at_picture(P.capture(wait))
    for i = 1, 3 do
      assert(math.abs(actual[i] - expected[i]) < 2 / 255,
        mode() .. ': ' .. P.show(actual) .. ', expected ' .. P.show(expected))
    end
  end
  expect(gray)
  D.key(wait, 'f12')
  D.eq(mode(), 'view', 'empty canvas')
  expect(gray)
  D.key(wait, 'a')
  D.enter(wait, 'gfx.setBackgroundColor(1, 0, 0)')
  expect(gray)
  D.key(wait, 'f12')
  D.eq(mode(), 'base', 'text to base')
  expect({ 1, 0, 0 })
  D.key(wait, 'f12')
  expect({ 1, 0, 0 })
  D.key(wait, 'f12')
  expect({ (1 + gray[1]) / 2, gray[2] / 2, gray[3] / 2 })
  D.key(wait, 'f12')
  expect(gray)
  hm_done()
end)

scenario('default-native-ground', function(wait)
  local name = 'h-native-gray'
  project(wait, name, '')
  local gray = P.cc().cfg.view.colors.terminal.bg
  local body = [[
function love.draw()
  gfx.setBlendMode('subtract')
  gfx.setColor(.25, .25, .25)
  gfx.rectangle('fill', 300, 150, 300, 200)
end
]]
  local function frame(set)
    P.put(name, 'main.lua', set .. body)
    D.enter(wait, 'run()')
    local color = at_picture(P.capture(wait))
    D.key(wait, 'C-q')
    return color
  end
  local explicit = frame('gfx.setBackgroundColor(gfx.getBackgroundColor())\n')
  local default = frame('')
  for i = 1, 3 do
    assert(math.abs(explicit[i] - (gray[i] - .25)) < 2 / 255,
      'subtract from explicitly set gray: ' .. P.show(explicit))
    assert(math.abs(default[i] - explicit[i]) < 2 / 255,
      'subtract from default gray: ' .. P.show(default)
      .. ', explicit gray: ' .. P.show(explicit))
  end
  hm_done()
end)

scenario('translucent-ground', function(wait)
  wait(.1)
  local name = 'h-screen-alpha'
  project(wait, name, '')
  D.enter(wait, 'compy.screen.show("base")')
  local backing = P.cc().cfg.view.colors.terminal.bg[1]
  for _, animated in ipairs({ false, true }) do
    for _, alpha in ipairs({ 0, 0.5, 1 }) do
      local lua = 'gfx.setBackgroundColor(0, 0, 0, ' .. alpha .. ')\n'
      if animated then lua = lua .. 'function love.draw()\n' end
      lua = lua .. DRAWS
      if animated then lua = lua .. 'end\n' end
      P.put(name, 'main.lua', lua)
      D.enter(wait, 'run()')
      if animated then D.key(wait, 'C-q') end
      D.eq(mode(), 'base', 'the pre-run view')
      local color = P.colors(P.capture(wait), 100, 100, 100, 40)
      local want = backing * (1 - alpha)
      for i = 1, 3 do
        assert(math.abs(color[i] - want) < 2 / 255,
          'ground at alpha ' .. alpha .. ' in base: ' .. P.show(color))
      end
    end
  end
  -- A color set inside love.draw takes effect on the next native clear.
  -- A transparent clear leaves the fixed gray backing visible.
  for _, change in ipairs({ 'first', 'next', 'clear' }) do
    local lua = [[
local frames = 0
function love.draw()
  frames = frames + 1
  gfx.setBackgroundColor(0, 0, 0, .5)
]]
    if change == 'clear' then
      lua = 'gfx.setBackgroundColor(1, 0, 0)\n' .. lua .. 'gfx.clear(0, 0, 0, 0)\n'
    end
    local last = change == 'next' and 2 or 1
    lua = lua .. DRAWS .. 'if frames == ' .. last .. ' then stop() end\nend\n'
    P.put(name, 'main.lua', lua)
    D.enter(wait, 'run()')
    D.eq(mode(), 'base', 'the final frame restores base')
    local img = P.capture(wait)
    local color = P.colors(img, 100, 100, 100, 40)
    assert(P.near(at_picture(img), YELLOW), 'the frame keeps the painted mark')
    local want = change == 'next' and backing / 2 or backing
    assert(math.abs(color[1] - want) < 2 / 255,
      change .. ' in the final frame: ' .. P.show(color))
  end
  -- A full clear and a scissored clear erase the same pixels inside
  -- the scissor. Only the scissored case preserves the blue outside.
  for _, partial in ipairs({ false, true }) do
    local clip = partial and 'gfx.setScissor(300, 150, 300, 200)' or ''
    P.put(name, 'main.lua', [[
gfx.setBackgroundColor(0, 0, 1, .5)
function love.draw()
  ]] .. clip .. [[
  gfx.clear(0, 0, 0, 0)
  gfx.setScissor()
  stop()
end
]])
    D.enter(wait, 'run()')
    D.enter(wait, 'gfx.setBackgroundColor(0, 1, 0)')
    local img = P.capture(wait)
    local center = at_picture(img)
    local outside = P.colors(img, 850, 300, 20, 20)
    local blue = { backing / 2, backing / 2, .5 + backing / 2 }
    local gray = { backing, backing, backing }
    for i = 1, 3 do
      assert(math.abs(center[i] - gray[i]) < 2 / 255, P.show(center))
      assert(math.abs(outside[i] - (partial and blue or gray)[i]) < 2 / 255,
        P.show(outside))
    end
  end
  -- Changing the ground leaves an earlier opaque frame clear in place.
  P.put(name, 'main.lua', [[
gfx.setBackgroundColor(1, 0, 0)
function love.draw()
  gfx.setBackgroundColor(0, 0, 0, .5)
  gfx.rectangle('fill', 300, 150, 300, 200)
  stop()
end
]])
  D.enter(wait, 'run()')
  D.eq(mode(), 'base', 'opaque frame restores base')
  local retained = P.colors(P.capture(wait), 100, 100, 100, 40)
  assert(P.near(retained, { 1, 0, 0 }), P.show(retained))

  -- A blend whose result depends on the native clear destination.
  P.put(name, 'main.lua', [[
gfx.setBackgroundColor(.6, .6, .6, .5)
function love.draw()
  gfx.setBlendMode('subtract')
  gfx.setColor(.2, .2, .2, 1)
  gfx.rectangle('fill', 300, 150, 300, 200)
end
]])
  D.enter(wait, 'run()')
  D.eq(mode(), 'view', 'subtractive blending in native picture view')
  local img = P.capture(wait)
  local subtracted = at_picture(img)
  local native_bg = P.colors(img, 100, 100, 100, 40)
  local native = .6 * .5 + backing * .5
  assert(math.abs(native_bg[1] - native) < 2 / 255, P.show(native_bg))
  assert(math.abs(subtracted[1] - (native - .2)) < 2 / 255, P.show(subtracted))
  D.key(wait, 'C-q')
  hm_done()
end)

scenario('picture-then-console', function(wait)
  wait(.1)
  project(wait, 'h-screen-a', DRAWS_LIVE)
  D.enter(wait, 'compy.screen.show("text")')
  local before = P.capture(wait)
  local ground = at_picture(before)
  D.enter(wait, 'run()')
  wait(.3)
  assert(mode() == 'view', 'a run that drew shows its '
    .. 'picture, the mode is ' .. mode())
  local shown = P.capture(wait)
  D.shot(wait, 'view')
  assert(P.near(at_picture(shown), YELLOW), 'the picture whole: '
    .. P.show(at_picture(shown)))
  D.key(wait, 'C-q')
  wait(.2)
  assert(mode() == 'text', 'a stop shows the console, the mode '
    .. 'is ' .. mode())
  assert(P.cc().model.output:is_drawn(), 'the picture is kept')
  local console = P.capture(wait)
  D.shot(wait, 'text-after-stop')
  assert(P.near(at_picture(console), ground), 'the console on its '
    .. 'ground: ' .. P.show(at_picture(console)) .. ', before the '
    .. 'run ' .. P.show(ground))
  hm_done()
end)

--- F12 steps through the modes over a kept picture, the status
--- line naming each (view>F12 on F12 into the picture for two
--- seconds), and any key goes back from the full picture to the
--- text, typing nothing
scenario('f12-and-any-key', function(wait)
  wait(.1)
  project(wait, 'h-screen-e', DRAWS)
  D.enter(wait, 'compy.screen.show("base")')
  D.enter(wait, 'run()')
  wait(.3)
  D.eq(mode(), 'base', 'a finished run restores base')
  assert(P.shows(P.drawn(wait), 'base>F12'), 'base status')
  D.shot(wait, 'base-status')
  assert(P.near(at_picture(P.capture(wait)), YELLOW), 'full color in base')
  D.key(wait, 'f12')
  D.eq(mode(), 'view', 'F12 enters picture')
  local banner = P.drawn(wait)
  assert(P.shows(banner, 'h-screen-e'),
    'the picture banner names the project')
  local words = { }
  for _, word in ipairs(banner) do words[word] = true end
  assert(words.view, 'the banner says view')
  assert(P.shows(banner, 'view>F12'),
    'the picture banner prints view>F12')
  D.shot(wait, 'picture-status')
  local shown = P.capture(wait)
  assert(P.near(at_picture(shown), YELLOW), 'the kept picture '
    .. 'whole: ' .. P.show(at_picture(shown)))
  D.key(wait, 'f12')
  D.eq(mode(), 'combined', 'F12 dims the picture')
  assert(P.shows(P.drawn(wait), 'combined>F12'), 'combined status')
  D.shot(wait, 'combined-status')
  D.key(wait, 'f12')
  D.eq(mode(), 'text', 'F12 hides the picture')
  assert(P.shows(P.drawn(wait), 'text>F12'), 'text status')
  D.shot(wait, 'text-status')
  D.key(wait, 'f12')
  D.key(wait, 'f12')
  D.key(wait, 'b')
  D.eq(mode(), 'text', 'a key goes back to the text, past '
    .. 'combined')
  D.eq(P.console_draft(), '', 'the key typed nothing')
  assert(not P.shows(P.drawn(wait), 'view>F12'),
    'leaving the picture drops view>F12 at once')
  -- draw onto the bottom row so we see the banner dim it and go
  D.enter(wait, 'love.graphics.setColor(1, .8, .2)')
  D.enter(wait, "love.graphics.rectangle('fill', 350, 565, 100, 35)")
  D.key(wait, 'f12')
  D.eq(mode(), 'view', 'F12 from base into the picture')
  assert(P.shows(P.drawn(wait), 'view>F12'),
    'view>F12 shows over the bottom row')
  local during = P.capture(wait)
  local dimmed = P.colors(during, 380, 570, 40, 20)
  assert(not P.near(dimmed, YELLOW), 'the banner dims its band: '
    .. P.show(dimmed))
  local edge = P.colors(during, 380, 598, 40, 2)
  assert(not P.near(edge, YELLOW), 'the banner dims to the bottom'
    .. ' edge: ' .. P.show(edge))
  wait(2.1)
  D.eq(mode(), 'view', 'two seconds keep the picture')
  assert(not P.shows(P.drawn(wait), 'view>F12'),
    'view>F12 is gone after two seconds')
  local clear_img = P.capture(wait)
  local clear = P.colors(clear_img, 380, 570, 40, 20)
  assert(P.near(clear, YELLOW), 'the band\'s picture is whole'
    .. ' again: ' .. P.show(clear))
  local clear_edge = P.colors(clear_img, 380, 598, 40, 2)
  assert(P.near(clear_edge, YELLOW), 'the bottom edge is whole'
    .. ' again: ' .. P.show(clear_edge))
  -- a running program gets no banner on F12 and keeps its keys
  D.key(wait, 'a')
  P.put('h-screen-e', 'main.lua', DRAWS
    .. 'function love.update() end\n'
    .. 'function love.keypressed() end\n')
  D.enter(wait, 'run()')
  wait(.2)
  D.eq(mode(), 'view', 'a live program shows its picture')
  assert(not P.shows(P.drawn(wait), 'view>F12'),
    'no banner when a live program draws first')
  D.key(wait, 'f12')
  D.key(wait, 'f12')
  D.key(wait, 'f12')
  D.key(wait, 'f12')
  D.eq(mode(), 'view', 'F12 returns to the live picture')
  assert(not P.shows(P.drawn(wait), 'view>F12'),
    'no banner on F12 while a program runs')
  D.key(wait, 'x')
  D.eq(mode(), 'view', 'a key goes to the running program')
  D.key(wait, 'C-q')
  wait(.2)
  hm_done()
end)

--- A draw-once program returns to the view from which it ran.
scenario('natural-end-restores-view', function(wait)
  project(wait, 'h-screen-d', DRAWS)
  D.enter(wait, 'compy.screen.show("text")')
  local ground = at_picture(P.capture(wait))
  D.enter(wait, 'run()')
  wait(.2)
  assert(not P.cc().run_live and mode() == 'text')
  assert(P.near(at_picture(P.capture(wait)), ground))
  D.key(wait, 'f12')
  D.eq(mode(), 'base', 'the kept picture under the terminal')
  assert(P.near(at_picture(P.capture(wait)), YELLOW))
  D.shot(wait, 'base-after-natural-end')
  hm_done()
end)

scenario('base-from-a-typed-line', function(wait)
  wait(.1)
  project(wait, 'h-screen-b', 'print("x")\n')
  D.enter(wait, 'compy.screen.show("text")')
  local before = P.capture(wait)
  local ground = at_picture(before)
  for i = 1, 8 do
    D.enter(wait, string.format(
      'print("line %d of the output, over the picture")', i))
  end
  D.enter(wait, "love.graphics.setColor(1, .8, .2)")
  assert(mode() == 'text', 'a line that draws nothing leaves the '
    .. 'text, the mode is ' .. mode())
  D.enter(wait,
    "love.graphics.rectangle('fill', 300, 150, 300, 200)")
  wait(.1)
  D.eq(mode(), 'base', 'a drawing at the prompt selects base from text')
  assert(P.near(at_picture(P.capture(wait)), YELLOW), 'full-color yellow')
  D.shot(wait, 'base-plain')
  D.key(wait, 'f12')
  D.key(wait, 'f12')
  local c = at_picture(P.capture(wait))
  for i = 1, 3 do
    assert(math.abs(c[i] - (ground[i] + YELLOW[i]) / 2) < 2 / 255,
      '50% terminal gray over yellow in combined: ' .. P.show(c))
  end
  D.shot(wait, 'combined-plain')
  --- a busy picture: circles in many colours
  D.enter(wait, 'for i = 0, 60 do '
    .. 'love.graphics.setColor(i % 3 / 2, i % 5 / 4, i % 7 / 6) '
    .. 'love.graphics.circle("fill", (i * 97) % 1000, '
    .. '(i * 53) % 560, 70) end')
  wait(.1)
  D.shot(wait, 'combined-busy')
  D.enter(wait, 'compy.screen.show("base")')
  D.shot(wait, 'base-busy')
  D.enter(wait, 'reset()')
  wait(.2)
  assert(mode() == 'base', 'reset() clears the canvas in base, the mode '
    .. 'is ' .. mode())
  assert(not P.cc().model.output:is_drawn(), 'reset() clears the '
    .. 'view')
  hm_done()
end)

scenario('pause-shows-console', function(wait)
  wait(.1)
  local before = project(wait, 'h-screen-c', PAUSES)
  local ground = at_picture(before)
  D.enter(wait, 'run()')
  wait(.1)
  assert(mode() == 'view', 'a program that draws shows its '
    .. 'picture, the mode is ' .. mode())
  wait(.5)
  D.in_state('inspect')
  assert(mode() == 'combined', 'a pause dims the picture, the mode '
    .. 'is ' .. mode())
  local out = P.console_text()
  assert(out:find('look here (F12 changes view)', 1, true),
    'the pause\'s text and picture hint in the output: ' .. out)
  D.eq(P.console_message(), nil, 'a pause leaves the band empty')
  local paused = P.capture(wait)
  D.shot(wait, 'paused')
  local dimmed = at_picture(paused)
  assert(not P.near(dimmed, ground) and not P.near(dimmed, YELLOW),
    'the debugger dims the paused drawing')
  for _ = 1, 3 do D.key(wait, 'f12') end
  D.eq(mode(), 'view', 'F12 reaches the paused frame')
  local frozen = P.capture(wait)
  D.shot(wait, 'paused-picture')
  assert(P.near(at_picture(frozen), YELLOW), 'the paused frame: '
    .. P.show(at_picture(frozen)))
  D.key(wait, 'a')
  D.eq(mode(), 'text', 'a key goes back to the text')
  D.eq(P.console_draft(), '', 'the key typed nothing')
  D.enter(wait, 'continue()')
  wait(.1)
  assert(mode() == 'view', 'continue() brings back the '
    .. 'picture, the mode is ' .. mode())
  assert(not P.shows(P.drawn(wait), 'view>F12'),
    'continue() into the picture shows no status line')
  D.key(wait, 'C-q')
  wait(.2)
  hm_done()
end)
