local M = {}

local lines = function(value)
  if value == nil then
    return {}
  elseif type(value) ~= "string" then
    value = vim.inspect(value)
  end
  local split = vim.split(value, "\n", { plain = true })
  if split[#split] == "" then
    split[#split] = nil
  end
  return split
end

M.sides = function(diff)
  if type(diff) ~= "table" then
    return nil
  end
  local before, after, prepared, header = {}, {}, {}, nil
  for _, part in ipairs(vim.islist(diff) and diff or { diff }) do
    if part.before ~= nil or part.after ~= nil then
      vim.list_extend(before, lines(part.before))
      vim.list_extend(after, lines(part.after))
      header = header or part.before_header or part.after_header
    else
      vim.list_extend(prepared, lines(part.prepared))
    end
  end
  if #before + #after > 0 then
    return { before = before, after = after, header = header }
  elseif #prepared > 0 then
    return { prepared = prepared }
  end
end

return M
