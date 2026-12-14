local M = {}

local cells = function(text)
  return #text:gsub("[\128-\191]", "")
end

local trail = function(keys, name)
  local chunks = { { " " } }
  for index, key in ipairs(keys) do
    if index > 1 then
      chunks[#chunks + 1] = { " › ", "KeytoolsFaint" }
    end
    chunks[#chunks + 1] = { key, "KeytoolsKey" }
  end
  if name then
    chunks[#chunks + 1] = { "   ", "KeytoolsFaint" }
    chunks[#chunks + 1] = { name, "KeytoolsGroup" }
  end
  return chunks
end

M.of = function(rows, keys, name)
  local key_width = 0
  for _, row in ipairs(rows) do
    key_width = math.max(key_width, cells(row.key))
  end
  local shown = { trail(keys, name), {} }
  for _, row in ipairs(rows) do
    shown[#shown + 1] = {
      { " " .. (" "):rep(key_width - cells(row.key)) },
      { row.key, "KeytoolsKey" },
      { "  " .. (row.desc or ""):gsub("^[^:]+: ", ""), "KeytoolsText" },
    }
  end
  return { rows = shown }
end

return M
