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
    if #specs == 0 then
      return
    end
    local ok, failure = pcall(pack.add, specs, { load = function() end, confirm = false })
    if ok then
      return
    end
    local reported = false
    for name, version in tostring(failure):gmatch("`([^`\n]+)`:\n[^\n]*`([^`\n]+)` is not a branch/tag/commit") do
      notice({ plugin = name, field = "version", message = version .. " is not a branch, tag or commit" })
      reported = true
    end
    if not reported then
      notice({ plugin = "vim.pack", field = "install", message = tostring(failure) })
    end
  end

  return adapter
end

return M
