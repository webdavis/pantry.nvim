local M = {}

M.split = function(entries)
  local split = { startup = {}, late = {}, events = {}, used = {} }
  for _, entry in ipairs(entries) do
    local group = type(entry.when) == "table" and split.events or split[entry.when]
    group[#group + 1] = entry
  end
  return split
end

return M
