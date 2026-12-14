local M = {}

local FOLDER = "\u{f07b}"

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

local text_of = function(row)
  local desc = (row.desc or ""):gsub("^[^:]+: ", "")
  if row.kind == "mapping" then
    return { "  " .. desc, "KeytoolsText" }
  end
  return { "  " .. FOLDER .. " " .. (row.desc and desc or row.count .. " keys"), "KeytoolsGroup" }
end

M.of = function(rows, keys, name)
  local key_width = 0
  for _, row in ipairs(rows) do
    key_width = math.max(key_width, cells(row.key))
  end
  local shown = { trail(keys, name), {} }
  for _, groups in ipairs({ false, true }) do
    for _, row in ipairs(rows) do
      if (row.kind ~= "mapping") == groups then
        shown[#shown + 1] = {
          { " " .. (" "):rep(key_width - cells(row.key)) },
          { row.key, "KeytoolsKey" },
          text_of(row),
        }
      end
    end
  end
  return { rows = shown }
end

return M
