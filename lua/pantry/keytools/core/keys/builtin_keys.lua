local sequence = require("pantry.keytools.core.keys.sequence")

local M = {}

local tables = {
  ["2."] = { "n" },
  ["2.1"] = { "o", "x" },
  ["2.2"] = { "n" },
  ["2.3"] = { "n" },
  ["2.4"] = { "n" },
  ["2.5"] = { "n" },
}

local written = function(chars)
  return (
    chars:gsub(" ", ""):gsub('^%["x%]', ""):gsub("CTRL%-<([^>]+)>", "<C-%1>"):gsub("CTRL%-([^<])", function(key)
      return "<C-" .. key:lower() .. ">"
    end)
  )
end

local record = function(mode, chars, desc, tag)
  local keys, arg = chars:match("^([^{]*){([^}]*)}")
  return { mode = mode, keys = sequence.split(written(keys or chars)), desc = desc, arg = arg, tag = tag }
end

local text = function(column)
  return column:match("^%s*%d?%s*(.-)%s*$")
end

local joined = function(desc, more)
  return desc == "" and more or desc .. " " .. more
end

M.read = function(lines)
  local records, modes, last = {}, nil, {}
  for _, line in ipairs(lines) do
    local heading = line:match("^(%d+%.%d*) ")
    local tag, chars, rest = line:match("^|([^|]+)|\t+([^\t]+)\t+(.*)$")
    if heading then
      modes, last = tables[heading], {}
    elseif chars and modes then
      last = {}
      for _, mode in ipairs(modes) do
        last[#last + 1] = record(mode, chars, text(rest), tag)
        records[#records + 1] = last[#last]
      end
    elseif line:match("^\t") then
      for _, record in ipairs(last) do
        record.desc = joined(record.desc, text(line))
      end
    else
      last = {}
    end
  end
  return records
end

return M
