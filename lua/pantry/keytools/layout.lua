local M = {}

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

M.of = function(_, keys, name)
  return { rows = { trail(keys, name) } }
end

return M
