local entry = require("pantry.packtools.entry")

local M = {}

M.check = function(written)
  local entries, problems = {}, {}
  for place, item in ipairs(written) do
    local normal, found = entry.check(item, place)
    entries[#entries + 1] = normal
    for _, problem in ipairs(found) do
      problems[#problems + 1] = problem
    end
  end
  return entries, problems
end

return M
