-- The mouse on the simulated board's buttons and pins. What a
-- press drives stays driven until the mouse button comes up,
-- wherever the pointer is then:
--
-- - button A or B: its pin goes to 0, pressed;
-- - the logo, or a pin, that is a touch input: it goes to 0,
--   touched;
-- - a pin that is a digital input: high or low, by the half of
--   the pin pressed;
-- - a pin that is an analog input: the higher on the pin, the
--   higher the value; this one follows the pointer as it moves.
--
-- A pin in any other mode, and the power connector, take no
-- press.

local pins = require("sim_pins")

local mouse = { }

-- The pins the buttons are on (MicroBitIO's buttonA and
-- buttonB)
local BUTTON_PINS = {
  A = "P5",
  B = "P11"
}

local held, dragged

--- @param place table
--- @param y number
--- @return integer high or low, by the half of place y is in
local function digitalAt(place, y)
  if y < (place.top + place.bottom) / 2 then
    return pins.FULL
  end
  return 0
end

--- @param place table
--- @param y number
--- @return integer 0 at the bottom of place, FULL at its top,
--- and no further when y is past them
local function analogAt(place, y)
  local up = (place.bottom - y) / (place.bottom - place.top)
  up = math.min(math.max(up, 0), 1)
  return math.floor(up * pins.FULL + 0.5)
end

--- The pin is driven to value until the mouse button comes up
--- @param pin table
--- @param value integer
local function hold(pin, value)
  held = pin
  pins.drive(pin, value)
end

--- A pin pressed, by its mode
--- @param pin table
--- @param place table
--- @param y number
local function pressPin(pin, place, y)
  if pin.touch then
    hold(pin, 0)
  elseif pin.mode == "digital_in" then
    hold(pin, digitalAt(place, y))
  elseif pin.mode == "analog_in" then
    hold(pin, analogAt(place, y))
    dragged = place
  end
end

--- The mouse button goes down on a place of the board
--- @param place table as board.placeAt gives it
--- @param y number
function mouse.press(place, y)
  local button_pin = BUTTON_PINS[place.name]
  if button_pin then
    hold(pins.by_name[button_pin], 0)
    return
  end
  local pin = pins.by_name[place.name]
  if pin then
    pressPin(pin, place, y)
  end
end

--- The pointer moves: an analog input held follows it
--- @param y number
function mouse.move(y)
  if dragged then
    pins.drive(held, analogAt(dragged, y))
  end
end

--- The mouse button comes up: what it held is let go
function mouse.release()
  if held then
    pins.drive(held, nil)
  end
  held = nil
  dragged = nil
end

return mouse
