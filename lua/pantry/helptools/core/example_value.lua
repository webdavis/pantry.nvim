return function(code)
  local fn = not loadstring(code) and loadstring("return " .. code)
  if not fn then
    return nil
  end
  local ok, value = pcall(setfenv(fn, {}))
  return ok and type(value) == "table" and value or nil
end
