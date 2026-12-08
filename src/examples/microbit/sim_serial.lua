-- The simulated board's USB serial port: the last bytes the
-- script sent out, kept for the screen

local serial = { }

-- How many of the bytes sent are kept
local KEEP = 256

serial.sent = ""

--- Bytes out of the board
--- @param text string
function serial.send(text)
  serial.sent = (serial.sent .. text):sub(-KEEP)
end

return serial
