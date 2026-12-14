local entry = require("pantry.packtools.entry")

local M = {}

M.check = function(written)
  local entries, problems = {}, {}
  for place = 1, table.maxn(written) do
    if written[place] ~= nil then
      local normal, found = entry.check(written[place], place)
      entries[#entries + 1] = normal
      for _, problem in ipairs(found) do
        problems[#problems + 1] = problem
      end
    end
  end
  return entries, problems
end

return M
