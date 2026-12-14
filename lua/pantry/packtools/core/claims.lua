local M = {}

local unclaimed = function(entry, key, owners, problems)
  local modes = {}
  for _, mode in ipairs(key.mode) do
    local owner = owners[mode .. " " .. key.lhs]
    if owner then
      local message = ("key %s in mode %s is already taken by %s"):format(key.lhs, mode, owner)
      problems[#problems + 1] = { plugin = entry.name, field = "keys", message = message }
    else
      owners[mode .. " " .. key.lhs] = entry.name
      modes[#modes + 1] = mode
    end
  end
  return modes
end

M.settle = function(entries)
  local owners, problems = {}, {}
  for _, entry in ipairs(entries) do
    if entry.keys then
      local kept = {}
      for _, key in ipairs(entry.keys) do
        local modes = unclaimed(entry, key, owners, problems)
        if #modes > 0 then
          kept[#kept + 1] = vim.tbl_extend("force", key, { mode = modes })
        end
      end
      entry.keys = kept
    end
  end
  return problems
end

return M
