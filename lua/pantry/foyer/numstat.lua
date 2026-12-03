local M = {}

M.counts = function(outputs, root)
  local counts = {}
  for slot = 1, table.maxn(outputs) do
    local fields = vim.split(outputs[slot] or "", "\0", { plain = true })
    local index = 1
    while index <= #fields do
      local added, removed, path = fields[index]:match("^([%d-]+)\t([%d-]+)\t(.*)$")
      if path == "" then
        path, index = fields[index + 2], index + 2
      end
      if path and added ~= "-" then
        local count = counts[root .. "/" .. path] or { added = 0, removed = 0 }
        count.added = count.added + tonumber(added)
        count.removed = count.removed + tonumber(removed)
        counts[root .. "/" .. path] = count
      end
      index = index + 1
    end
  end
  return counts
end

return M
