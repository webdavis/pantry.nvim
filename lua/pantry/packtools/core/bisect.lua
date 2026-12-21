local M = {}

M.rolled = function(suspects)
  return vim.list_slice(suspects, 1, math.ceil(#suspects / 2))
end

M.narrow = function(suspects, answer)
  local rolled = M.rolled(suspects)
  return answer == "good" and rolled or vim.list_slice(suspects, #rolled + 1)
end

M.moves = function(records, held_before, held_after)
  local rev = function(name, held)
    return vim.tbl_contains(held, name) and records[name].from or records[name].to
  end
  local rows = {}
  for name in vim.spairs(records) do
    local from, to = rev(name, held_before), rev(name, held_after)
    if from ~= to then
      rows[#rows + 1] = { plugin = name, from = from, to = to }
    end
  end
  return rows
end

return M
