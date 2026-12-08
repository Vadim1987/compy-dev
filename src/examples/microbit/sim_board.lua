-- The simulated board as it is drawn: both sides of the PCB,
-- from the official SVG, and over them the parts whose look
-- follows the board: the LEDs of the matrix, the serial LED,
-- and the strips of the edge connector. The power LED, always
-- on, is the PCB's own. sim_pcb.lua draws the PCB, once, into a
-- canvas; sim_pcb_parts.lua draws each part, in the colour
-- given here. svg2love makes both from the SVG
-- (doc/examples/microbit).

local draw_pcb = require("sim_pcb")
local parts = require("sim_pcb_parts")
local events = require("sim_events")
local serial = require("sim_serial")

local board = { }

-- The drawing's size: the SVG's, 1060 by 440, made 1024 wide
board.WIDTH = 1024
board.HEIGHT = 425

-- How bright an LED of the matrix is, 0 to BRIGHTEST, as the
-- display counts it
local BRIGHTEST = 255
-- An LED off, and fully on, as the SVG has them
local LED_OFF = {
  0.302,
  0.302,
  0.302
}
local LED_ON = {
  1,
  0,
  0
}
-- A strip at 0 V and at 3 V: metallic blue and metallic red,
-- as deep as the SVG's metallic yellow of an input (#d4aa00)
local LOW = {
  0,
  0.333,
  0.831
}
local HIGH = {
  0.831,
  0,
  0
}
-- The strips of the power connector, always at their voltage
local POWER_CONNECTOR = {
  ["3V"] = HIGH,
  GND = LOW
}
-- An output's colour, by its level
local LEVEL = {
  [0] = LOW,
  [1] = HIGH
}
-- How long the serial LED stays lit after a byte, in ms
local SERIAL_LIT = 100

-- The LEDs of the matrix, by row, top first, and by column,
-- left first, as the front shows them
local MATRIX = { }
local SERIAL_LED = "rect653"
-- The strips of the edge connector, each part with its strip's
-- name: front and back, left to right as the front shows them.
-- The big pads of the front are not here, but in PADS.
local STRIPS = { }
-- The big pads of the front share one path. Each is drawn on
-- its own, cut to its box: its left edge, x, here; the rest of
-- the box is the same for all.
local PAD_PATH = "path1295"
local PADS = { }

--- A row of the matrix: its LEDs' parts, left to right
local function addRow(...)
  table.insert(MATRIX, { ... })
end

addRow(
  "rect1029",
  "rect1035",
  "rect1043",
  "rect1049",
  "rect1057"
)
addRow(
  "rect1063",
  "rect1071",
  "rect1079",
  "rect1087",
  "rect1095"
)
addRow(
  "rect1103",
  "rect1111",
  "rect1119",
  "rect1127",
  "rect1135"
)
addRow(
  "rect1143",
  "rect1149",
  "rect1157",
  "rect1165",
  "rect1173"
)
addRow(
  "rect1179",
  "rect1185",
  "rect1191",
  "rect1199",
  "rect1205"
)

--- Parts of a strip of the edge connector
--- @param name string the strip's
local function addStrip(name, ...)
  for _, id in ipairs({ ... }) do
    table.insert(STRIPS, {
      name = name,
      id = id
    })
  end
end

addStrip("P3", "path1293", "path869")
addStrip("P0", "path909", "path859")
addStrip("P4", "path1291", "path871")
addStrip("P5", "path1289", "path873")
addStrip("P6", "path1287", "path875")
addStrip("P7", "path1285", "path877")
addStrip("P1", "path911", "path861")
addStrip("P8", "path1283", "path879")
addStrip("P9", "path1281", "path881")
addStrip("P10", "path1279", "path883")
addStrip("P11", "path1277", "path885")
addStrip("P12", "path1275", "path887")
addStrip("P2", "path913", "path863")
addStrip("P13", "path1273", "path889")
addStrip("P14", "path1271", "path891")
addStrip("P15", "path1269", "path893")
addStrip("P16", "path1267", "path895")
addStrip("3V", "path1265", "path897", "path915")
addStrip("3V", "path865", "path1263", "path899")
addStrip("P19", "path1261", "path901")
addStrip("P20", "path1259", "path903")
addStrip("GND", "path1257", "path905", "path917")
addStrip("GND", "path867", "path1255", "path907")

--- A big pad of the front
--- @param name string
--- @param x number its left edge
local function addPad(name, x)
  table.insert(PADS, {
    name = name,
    x = x
  })
end

addPad("P0", 39.61)
addPad("P1", 133.46)
addPad("P2", 239.38)
addPad("3V", 345.31)
addPad("GND", 439.16)

local PAD_Y = 324.75
local PAD_WIDTH = 47.82
local PAD_HEIGHT = 85.82

--- The PCB, drawn once
--- @return love.Canvas
local function pcbCanvas()
  local canvas = gfx.newCanvas(board.WIDTH, board.HEIGHT)
  gfx.setCanvas({
    canvas,
    stencil = true
  })
  draw_pcb()
  gfx.setCanvas()
  return canvas
end

local pcb = pcbCanvas()

--- The matrix, dark: by row and column, as MATRIX
--- @return table
local function darkMatrix()
  local leds = { }
  for row, ids in ipairs(MATRIX) do
    leds[row] = { }
    for col in ipairs(ids) do
      leds[row][col] = 0
    end
  end
  return leds
end

--- The board starts afresh: the matrix dark, every pin an
--- input. board.outputs holds the level, 0 or 1, of each pin
--- set as an output, by its name; a pin not there is an input.
function board.open()
  board.leds = darkMatrix()
  board.outputs = { }
end

--- @param from number
--- @param to number
--- @param t number how far from from to to, 0 to 1
--- @return number
local function mix(from, to, t)
  return from + (to - from) * t
end

--- @param brightness integer 0 to BRIGHTEST
local function setLedColor(brightness)
  local t = brightness / BRIGHTEST
  gfx.setColor(
    mix(LED_OFF[1], LED_ON[1], t),
    mix(LED_OFF[2], LED_ON[2], t),
    mix(LED_OFF[3], LED_ON[3], t)
  )
end

local function drawMatrix()
  for row, ids in ipairs(MATRIX) do
    for col, id in ipairs(ids) do
      setLedColor(board.leds[row][col])
      parts[id].draw()
    end
  end
end

--- @param id string
--- @param color table
local function drawPart(id, color)
  gfx.setColor(color)
  parts[id].draw()
end

--- The serial LED's colour: its own, lit, for a while after a
--- byte went through the port, otherwise an LED's off
--- @return table
local function serialColor()
  local last = serial.last_byte
  if last and events.now() - last < SERIAL_LIT then
    return parts[SERIAL_LED].color
  end
  return LED_OFF
end

--- A strip's colour: the power connector's at its voltage; a
--- pin's at its level when an output, its own when an input
--- @param name string
--- @param id string a part of the strip
--- @return table
local function stripColor(name, id)
  local power = POWER_CONNECTOR[name]
  if power then
    return power
  end
  local level = board.outputs[name]
  if level then
    return LEVEL[level]
  end
  return parts[id].color
end

local function drawStrips()
  for _, strip in ipairs(STRIPS) do
    drawPart(strip.id, stripColor(strip.name, strip.id))
  end
  for _, pad in ipairs(PADS) do
    gfx.setScissor(pad.x, PAD_Y, PAD_WIDTH, PAD_HEIGHT)
    drawPart(PAD_PATH, stripColor(pad.name, PAD_PATH))
  end
  gfx.setScissor()
end

--- The board as it is now
function board.draw()
  gfx.setColor(Color[Color.white + Color.bright])
  gfx.setBlendMode("alpha", "premultiplied")
  gfx.draw(pcb)
  gfx.setBlendMode("alpha")
  drawMatrix()
  drawPart(SERIAL_LED, serialColor())
  drawStrips()
end

return board
