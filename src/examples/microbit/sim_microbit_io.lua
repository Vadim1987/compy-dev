-- The microbit.io module of the simulated board: each function
-- as source/codal-lua.cpp in microbit-lua has it, its arguments
-- read in the same order. A pin is a handle a script gets from
-- getPin; sim_pins.lua does what CODAL does with the pin.
-- Servos and pulses the simulator does not have.

local args = require("sim_args")
local pins = require("sim_pins")
local unsupported = require("sim_unsupported")

local m = { }

-- What getAnalogPeriodUs gives a pin that is not an analog
-- output, cut to a uint32_t: DEVICE_NOT_SUPPORTED, -1002
local NOT_SUPPORTED_US = 4294966294

--- The pin a handle stands for, checked as luaL_checkPin
--- checks it
--- @param handle any
--- @param fname string
--- @return table
local function pinArg(handle, fname)
  local pin = pins.by_handle[handle]
  args.check(
    pin ~= nil,
    1,
    fname,
    "lightuserdata expected, got " .. type(handle)
  )
  return pin
end

--- @param n integer from 0 to 32, as MicroBitIO lists the pins
function m.getPin(n)
  n = args.integer(n, 1, "getPin")
  args.check(
    0 <= n and n < #(pins.list),
    1,
    "getPin",
    "from 0 to 32"
  )
  return pins.list[n + 1].handle
end

function m.setDigitalValue(handle, value)
  local pin = pinArg(handle, "setDigitalValue")
  value = args.integer(value, 2, "setDigitalValue")
  return pins.setDigitalValue(pin, value)
end

function m.getDigitalValue(handle)
  return pins.getDigitalValue(pinArg(handle, "getDigitalValue"))
end

function m.setAnalogValue(handle, value)
  local pin = pinArg(handle, "setAnalogValue")
  value = args.integer(value, 2, "setAnalogValue")
  return pins.setAnalogValue(pin, value)
end

function m.getAnalogValue(handle)
  return pins.getAnalogValue(pinArg(handle, "getAnalogValue"))
end

function m.isInput(handle)
  return pins.isInput(pinArg(handle, "isInput"))
end

function m.isOutput(handle)
  return pins.isOutput(pinArg(handle, "isOutput"))
end

function m.isDigital(handle)
  return pins.isDigital(pinArg(handle, "isDigital"))
end

function m.isAnalog(handle)
  return pins.isAnalog(pinArg(handle, "isAnalog"))
end

function m.isTouched(handle)
  return pins.isTouched(pinArg(handle, "isTouched"))
end

function m.setAnalogPeriod(handle, ms)
  local pin = pinArg(handle, "setAnalogPeriod")
  ms = args.integer(ms, 2, "setAnalogPeriod")
  return pins.setAnalogPeriodUs(pin, ms * 1000 % args.UINT32)
end

function m.setAnalogPeriodUs(handle, us)
  local pin = pinArg(handle, "setAnalogPeriodUs")
  us = args.uint32(us, 2, "setAnalogPeriodUs")
  return pins.setAnalogPeriodUs(pin, us)
end

function m.getAnalogPeriodUs(handle)
  return pins.getAnalogPeriodUs(
    pinArg(handle, "getAnalogPeriodUs")
  )
end

--- As on the board: CODAL divides getAnalogPeriodUs by 1000
--- before it looks, so a pin that is not an analog output gives
--- DEVICE_NOT_SUPPORTED, read as a uint32_t, divided by 1000
function m.getAnalogPeriod(handle)
  local pin = pinArg(handle, "getAnalogPeriod")
  local us = pins.getAnalogPeriodUs(pin) or NOT_SUPPORTED_US
  return math.floor(us / 1000)
end

function m.setPullUp(handle)
  pins.setPull(pinArg(handle, "setPullUp"), "up")
  return true
end

function m.setPullDown(handle)
  pins.setPull(pinArg(handle, "setPullDown"), "down")
  return true
end

function m.setPullNone(handle)
  pins.setPull(pinArg(handle, "setPullNone"), "none")
  return true
end

--- The board's pins do not have it: DEVICE_NOT_IMPLEMENTED
function m.drainPin(handle)
  pinArg(handle, "drainPin")
  return false
end

function m.eventOnEdge(handle)
  pins.eventOnEdge(pinArg(handle, "eventOnEdge"))
  return true
end

function m.eventOnTouch(handle)
  pins.isTouched(pinArg(handle, "eventOnTouch"))
  return true
end

function m.eventNone(handle)
  pins.eventNone(pinArg(handle, "eventNone"))
  return true
end

function m.isActive(handle)
  return pins.isActive(pinArg(handle, "isActive"))
end

function m.setPolarity(handle, polarity)
  local pin = pinArg(handle, "setPolarity")
  polarity = args.integer(polarity, 2, "setPolarity")
  pins.setActiveHi(pin, polarity ~= 0)
end

function m.getPolarity(handle)
  return pins.getPolarity(pinArg(handle, "getPolarity"))
end

function m.setActiveHi(handle)
  pins.setActiveHi(pinArg(handle, "setActiveHi"), true)
end

function m.setActiveLo(handle)
  pins.setActiveHi(pinArg(handle, "setActiveLo"), false)
end

function m.disconnect(handle)
  pins.disconnect(pinArg(handle, "disconnect"))
end

unsupported.add(m, "setServoValue setServoPulseUs pulseUs" ..
    " getPulseUs eventOnPulse")

return m
