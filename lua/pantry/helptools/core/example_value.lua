local STEPS = 100000

return function(code)
  local fn = not loadstring(code) and loadstring("return " .. code)
  if not fn then
    return nil
  end
  local steps = 0
  if jit then
    jit.off(fn, true)
  end
  debug.sethook(function()
    steps = steps + 1
    if steps > STEPS then
      debug.sethook()
      error("the example runs too long")
    end
  end, "", 1)
  local ok, value = pcall(setfenv(fn, {}))
  debug.sethook()
  return ok and type(value) == "table" and value or nil
end
