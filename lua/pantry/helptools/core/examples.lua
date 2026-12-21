local example_value = require("pantry.helptools.core.example_value")
local example_diff = require("pantry.helptools.core.example_diff")

local blocks = function(lines)
  local found, code = {}, nil
  for number, line in ipairs(lines) do
    if code and (line:match("^<") or line:match("^%S")) then
      found[#found + 1] = code
      code = nil
    elseif code then
      code.lines[#code.lines + 1] = line
    end
    if not code and line:match(">lua%s*$") then
      code = { line = number + 1, lines = {} }
    end
  end
  return found
end

local options_of = function(value)
  local spec = type(value[1]) == "string" or value.src ~= nil or value.dir ~= nil
  return spec and type(value.opts) == "table" and value.opts or value
end

return function(lines, settings)
  return vim.tbl_map(function(block)
    local value = example_value(table.concat(block.lines, "\n"))
    if not value then
      return { line = block.line, runnable = false }
    end
    return { line = block.line, runnable = true, rows = example_diff(options_of(value), settings) }
  end, blocks(lines))
end
