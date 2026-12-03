local M = {}

M.worth_pinning = function(chain)
  local kept = {}
  for _, scope in ipairs(chain) do
    if scope.text:find("[%w_]") then
      kept[#kept + 1] = scope
    end
  end
  return kept
end

return M
