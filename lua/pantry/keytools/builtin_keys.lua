local sequence = require("pantry.keytools.sequence")

local M = {}

local written = function(chars)
  return (chars:gsub("CTRL%-(.)", function(key)
    return "<C-" .. key:lower() .. ">"
  end))
end

M.read = function(lines)
  local records = {}
  for _, line in ipairs(lines) do
    local chars, rest = line:match("^|[^|]+|\t+([^\t]+)\t+(.*)$")
    if chars then
      records[#records + 1] = {
        mode = "n",
        keys = sequence.split(written(chars)),
        desc = rest:match("^%s*%d?%s*(.-)%s*$"),
      }
    end
  end
  return records
end

return M
