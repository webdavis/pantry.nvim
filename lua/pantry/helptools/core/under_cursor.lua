local link_at = require("pantry.helptools.core.peek").link_at

local call = function(line)
  return line:match("^([%w_.:]+%(.*%))$")
end

-- `number` is 1-based and `col` 0-based, as the cursor gives them.
return function(lines, number, col)
  local line = lines[number] or ""
  local link = link_at(line, col)
  if link then
    return { kind = "link", name = link }
  end
  local name, value = line:match("^%s*([%w_.<>%-]+)%s+= (.+)$")
  if name then
    return { kind = "setting", name = name, value = value }
  end
  name = line:match("^(:%u%w*)")
  if name then
    return { kind = "command", name = name }
  end
  name = call(line) or line:match("^    %S") and call(lines[number - 1] or "")
  if name then
    return { kind = "function", name = name }
  end
  name = line:match("%*([^*%s|]+)%*$")
  if name then
    return { kind = "section", name = name }
  end
  return { kind = "page" }
end
