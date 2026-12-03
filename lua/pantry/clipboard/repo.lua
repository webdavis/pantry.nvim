local M = {}

M.git = function(path, args, stdin, system)
  if path == "" then
    return nil
  end
  local cmd = vim.list_extend({ "git" }, args)
  local started, job = pcall(system, cmd, { text = true, cwd = vim.fs.dirname(path), stdin = stdin })
  local result = started and job:wait()
  if not result or result.code ~= 0 then
    return nil
  end
  return vim.trim(result.stdout)
end

return M
