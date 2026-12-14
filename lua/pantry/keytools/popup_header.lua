local M = {}

M.of = function(keys, name, label)
  local chunks = { { " " } }
  for index, key in ipairs(keys) do
    if index > 1 then
      chunks[#chunks + 1] = { " › ", "KeytoolsFaint" }
    end
    chunks[#chunks + 1] = { label(key), "KeytoolsKey" }
  end
  if name then
    chunks[#chunks + 1] = { "   ", "KeytoolsFaint" }
    chunks[#chunks + 1] = { name, "KeytoolsGroup" }
  end
  return chunks
end

return M
