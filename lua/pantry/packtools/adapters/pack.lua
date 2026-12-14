local M = {}

M.new = function(pack, notice)
  local adapter = {}

  adapter.add = function(entries)
    local specs = {}
    for _, entry in ipairs(entries) do
      if entry.src then
        specs[#specs + 1] = { name = entry.name, src = entry.src, version = entry.version }
      end
    end
    local ok, failure = pcall(pack.add, specs, { load = false, confirm = false })
    if ok then
      return
    end
    for name, version in tostring(failure):gmatch("`([^`\n]+)`:\n[^\n]*`([^`\n]+)` is not a branch/tag/commit") do
      notice({ plugin = name, field = "version", message = version .. " is not a branch, tag or commit" })
    end
  end

  return adapter
end

return M
