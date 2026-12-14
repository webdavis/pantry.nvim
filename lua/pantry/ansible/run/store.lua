local M = {}

M.new = function(path)
  local store = {}

  store.read = function()
    local file = io.open(path, "r")
    if not file then
      return {}
    end
    local text = file:read("*a")
    file:close()
    local decoded, records = pcall(vim.json.decode, text, { luanil = { object = true, array = true } })
    return decoded and vim.islist(records) and records or {}
  end

  store.write = function(records)
    vim.fn.mkdir(vim.fs.dirname(path), "p")
    local partial = ("%s.%d"):format(path, vim.fn.getpid())
    if vim.fn.writefile({ vim.json.encode(records) }, partial) == 0 then
      os.rename(partial, path)
    end
  end

  return store
end

return M
