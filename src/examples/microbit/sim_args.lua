-- Arguments of the simulated board's functions, checked as the
-- board's C code checks them (luaL_checkinteger and the like),
-- with the same words when one is wrong.

local args = { }

-- Where a uint32_t wraps
args.UINT32 = 4294967296

--- Stop with the board's words for a wrong argument
--- @param n integer which argument
--- @param fname string the function's name
--- @param expected string what it takes
--- @param got any what it was given
local function wrong(n, fname, expected, got)
  local text = "bad argument #%d to '%s' (%s expected, got %s)"
  error(text:format(n, fname, expected, type(got)), 0)
end

--- A number, or a string that reads as one, as an integer: cut
--- towards zero, as the board's C cast cuts it
--- @param value any
--- @param n integer which argument
--- @param fname string the function's name
--- @return integer
function args.integer(value, n, fname)
  local number = tonumber(value)
  if not number then
    wrong(n, fname, "number", value)
  end
  local whole = math.modf(number)
  return whole
end

--- A string, or a number as its text
--- @param value any
--- @param n integer which argument
--- @param fname string the function's name
--- @return string
function args.string(value, n, fname)
  local kind = type(value)
  if kind ~= "string" and kind ~= "number" then
    wrong(n, fname, "string", value)
  end
  return tostring(value)
end

--- An integer as the board's C casts it to a uint32_t: a
--- negative one wraps around to a large one
--- @param value any
--- @param n integer which argument
--- @param fname string the function's name
--- @return integer
function args.uint32(value, n, fname)
  return args.integer(value, n, fname) % args.UINT32
end

--- An argument of one type, checked as luaL_checktype checks it
--- @param value any
--- @param kind string the type it must be
--- @param n integer which argument
--- @param fname string the function's name
--- @return any value
function args.typed(value, kind, n, fname)
  if type(value) ~= kind then
    wrong(n, fname, kind, value)
  end
  return value
end

return args
