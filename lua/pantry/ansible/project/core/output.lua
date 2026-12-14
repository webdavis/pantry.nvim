local M = {}

M.problem = function(stderr, code)
  local last
  for line in (stderr or ""):gmatch("[^\n]+") do
    local found = line:match("^%[ERROR%]:%s*(.*)") or line:match("^ERROR!%s*(.*)")
    if found then
      return found
    end
    if not line:match("^%[WARNING%]") and not line:match("Warning") and not line:match("^%s") then
      last = line
    end
  end
  return last or ("Ansible stopped with exit %d"):format(code)
end

M.decode = function(stdout)
  local start = (stdout or ""):find("[{[]")
  if not start then
    return nil
  end
  local ok, decoded = pcall(vim.json.decode, stdout:sub(start), { luanil = { object = true, array = true } })
  return ok and decoded or nil
end

return M
