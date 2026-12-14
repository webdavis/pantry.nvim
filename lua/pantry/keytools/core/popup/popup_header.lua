local row_fit = require("pantry.keytools.core.popup.row_fit")

local M = {}

local trail = function(keys, label, filter)
  local chunks = { { " " } }
  for index, key in ipairs(keys) do
    if index > 1 then
      chunks[#chunks + 1] = { " › ", "KeytoolsFaint" }
    end
    chunks[#chunks + 1] = { label(key), "KeytoolsKey" }
  end
  if filter then
    chunks[#chunks + 1] = #keys > 0 and { " › ", "KeytoolsFaint" } or nil
    chunks[#chunks + 1] = { "/" .. filter, "KeytoolsKey" }
  end
  return chunks
end

M.need = function(keys, name, look, filter)
  return row_fit.width(trail(keys, look.label, filter), look.cells) + (name and 2 + look.cells(name) or 0) + 1
end

M.of = function(keys, name, look, width, filter)
  local chunks = trail(keys, look.label, filter)
  if name then
    local used = row_fit.width(chunks, look.cells) + look.cells(name) + 1
    chunks[#chunks + 1] = { (" "):rep(math.max(2, width - used)) }
    chunks[#chunks + 1] = { name:upper(), "KeytoolsHeader" }
  end
  return chunks
end

M.rule = function(width)
  return { { " " }, { ("─"):rep(width - 2), "KeytoolsRule" } }
end

return M
