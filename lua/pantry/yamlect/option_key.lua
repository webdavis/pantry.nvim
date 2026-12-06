return function(key, quoted)
  local kind = type(key)
  if kind == "string" then
    return not quoted and key:match("^[%a_][%w_]*$") and "." .. key or ("[%q]"):format(key)
  end
  if kind == "number" or kind == "boolean" then
    return "[" .. tostring(key) .. "]"
  end
  return "[<" .. kind .. " key>]"
end
