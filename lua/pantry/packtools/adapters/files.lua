local M = {}

M.root = function(entry)
  return entry.dir or vim.fn.globpath(vim.o.packpath, "pack/*/opt/" .. entry.name, false, true)[1]
end

M.exists = function(path)
  return vim.fn.isdirectory(path) == 1
end

M.listing = function(entries)
  local listing = {}
  for _, entry in ipairs(entries) do
    local modules = {}
    local lua = (M.root(entry) or "") .. "/lua/"
    for _, file in ipairs(vim.fn.globpath(lua, "**/*.lua", false, true)) do
      local name = file:sub(#lua + 1):gsub("%.lua$", ""):gsub("/init$", ""):gsub("/", ".")
      modules[#modules + 1] = name
    end
    listing[#listing + 1] = { plugin = entry.name, modules = modules }
  end
  return listing
end

return M
