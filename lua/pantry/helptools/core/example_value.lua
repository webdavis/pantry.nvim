return function(code)
  local fn = not loadstring(code) and loadstring("return " .. code)
  return fn and fn() or nil
end
