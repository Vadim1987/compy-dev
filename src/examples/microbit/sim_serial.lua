-- The simulated board's USB serial port: the last bytes the
-- script sent out, kept for the screen, and when the last byte
-- went through, for the serial LED

local events = require("sim_events")

local serial = { }

-- How many of the bytes sent are kept
local KEEP = 256

serial.sent = ""
-- serial.last_byte: when the last byte went through, in ms
-- since the board started; none before the first

--- Bytes out of the board
--- @param text string
function serial.send(text)
  serial.sent = (serial.sent .. text):sub(-KEEP)
  serial.last_byte = events.now()
end

return serial
