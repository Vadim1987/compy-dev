-- The micro:bit simulator. sim(file) in the tools is to run it
-- as run(nil, "simulator.lua", file): the script in the file,
-- or
-- the one a firmware file keeps, runs here as on the board.
-- Esc ends the simulation.

local events = require("sim_events")
local script = require("sim_script")
local serial = require("sim_serial")
local board = require("sim_board")
local microbit = require("sim_microbit")
local hex = require("hex")

local filename = ...

-- The board's modules the simulator has, by name
local MODULES = { microbit = microbit }
-- Where the screen's text starts, under the board, and its
-- colour
local TEXT_X = 10
local TEXT_Y = board.HEIGHT + 10
local TEXT_COLOR = Color[Color.white + Color.bright]
-- How many of the texts the display scrolled are shown
local SHOWN = 4

-- What the display was asked to scroll: the script's mistakes
local scrolled = { }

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

--- Text the display scrolls
--- @param text string
local function scroll(text)
  table.insert(scrolled, text)
  if SHOWN < #scrolled then
    table.remove(scrolled, 1)
  end
end

--- A handler's mistake, said on the port and on the display
--- @param text string
local function mistake(text)
  serial.send("\r\nRuntime error: " .. text .. "\r\n")
  scroll(text)
end

--- What stopped the script, on the display
--- @param title string
--- @param err any
local function fail(title, err)
  scroll(title)
  local text = events.textOf(err)
  if text then
    scroll(text)
  end
end

function love.update()
  events.step()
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
  board.draw()
  gfx.setColor(TEXT_COLOR)
  printLine(0, filename)
  printLine(1, events.now() .. " ms")
  printLine(2, serial.sent)
  printLine(3, table.concat(scrolled, " "))
end

board.open()
local env = script.open(MODULES)
events.open(env, {
  source = microbit.DEVICE_ID_SERIAL,
  value = microbit.CODAL_SERIAL_EVT_HEAD_MATCH,
  timestamp = 0
}, mistake)
script.boot(scriptIn(filename), fail)
