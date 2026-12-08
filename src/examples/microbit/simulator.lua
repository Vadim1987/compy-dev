-- The micro:bit simulator. sim(file) in the tools is to run it
-- as run(nil, "simulator.lua", file): the script in the file,
-- or
-- the one a firmware file keeps, runs here as on the board.
-- The mouse presses the board's buttons and drives its pins;
-- the reset button on the back starts the board again. Esc ends
-- the simulation.

local events = require("sim_events")
local script = require("sim_script")
local serial = require("sim_serial")
local board = require("sim_board")
local display = require("sim_display")
local pins = require("sim_pins")
local mouse = require("sim_mouse")
local microbit = require("sim_microbit")
local hex = require("hex")

local filename = ...

-- The board's modules the simulator has, by name
local MODULES = {
  microbit = microbit,
  ["microbit.display"] = require("sim_microbit_display"),
  ["microbit.io"] = require("sim_microbit_io")
}
-- Where the screen's text starts, under the board, and its
-- colour
local TEXT_X = 10
local TEXT_Y = board.HEIGHT + 10
local TEXT_COLOR = Color[Color.white + Color.bright]
-- The mouse button that presses: the primary one
local PRESS = 1

--- The script in a file: a Lua file as it is, the one kept
--- inside a firmware file
--- @param name string
--- @return string
local function scriptIn(name)
  local text = readfile(name)
  if name:lower():match("%.hex$") then
    return hex.script(hex.parse(text))
  end
  return text
end

--- A handler's mistake, said on the port and scrolled by on
--- the display (lua_events_mistake)
--- @param text string
local function mistake(text)
  serial.send("\r\nRuntime error: " .. text .. "\r\n")
  display.scrollAsync(text, display.DEFAULT_SCROLL_SPEED)
end

--- What stopped the script, scrolled by on the display, as
--- source/main.cpp does
--- @param title string
--- @param err any
local function fail(title, err)
  display.scroll(title, display.DEFAULT_SCROLL_SPEED)
  local text = events.textOf(err)
  if text then
    display.scroll(text, display.DEFAULT_SCROLL_SPEED)
  end
end

local source = scriptIn(filename)

--- The board starts, or starts again: everything afresh, and
--- the script from its beginning. What it sent through the port
--- stays sent.
local function start()
  board.open()
  display.open()
  pins.open()
  local env = script.open(MODULES)
  events.open(env, {
    source = microbit.DEVICE_ID_SERIAL,
    value = microbit.CODAL_SERIAL_EVT_HEAD_MATCH,
    timestamp = 0
  }, mistake)
  script.boot(source, fail)
end

function love.update()
  display.update()
  pins.update()
  events.step()
end

function love.mousepressed(x, y, button)
  local place = board.placeAt(x, y)
  if button ~= PRESS or not place then
    return
  end
  if place.name == "RESET" then
    start()
  else
    mouse.press(place, y)
  end
end

function love.mousemoved(_, y)
  mouse.move(y)
end

function love.mousereleased(_, _, button)
  if button == PRESS then
    mouse.release()
  end
end

function love.keypressed(key)
  if key == "escape" then
    stop()
  end
end

--- A line of the screen's text, the first numbered 0
--- @param n integer
--- @param text string
local function printLine(n, text)
  local height = gfx.getFont():getHeight()
  gfx.print(text, TEXT_X, TEXT_Y + n * height)
end

function love.draw()
  display.render(board.leds)
  board.draw()
  gfx.setColor(TEXT_COLOR)
  printLine(0, filename)
  printLine(1, events.now() .. " ms")
  printLine(2, serial.sent)
end

start()
