local STEPS, KILOBYTES = 100000, 16 * 1024

return function(code)
  local fn = not loadstring(code) and (loadstring("return " .. code) or loadstring("return {" .. code .. "}"))
  if not fn then
    return nil
  end
  local steps, start = 0, collectgarbage("count")
  if jit then
    jit.off(fn, true)
  end
  debug.sethook(function()
    steps = steps + 1
    if steps > STEPS or collectgarbage("count") - start > KILOBYTES then
      debug.sethook()
      error("the example costs too much")
    end
  end, "", 1)
  local strings = getmetatable("")
  local methods = strings.__index
  strings.__index = nil
  local ok, value = pcall(setfenv(fn, {}))
  debug.sethook()
  strings.__index = methods
  return ok and type(value) == "table" and value or nil
end
