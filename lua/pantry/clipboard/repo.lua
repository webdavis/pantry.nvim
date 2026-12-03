local M = {}

M.git = function(path, args, stdin, system)
  if path == "" then
    return nil
  end
  local cmd = vim.list_extend({ "git" }, args)
  local started, job = pcall(system, cmd, { text = true, cwd = vim.fs.dirname(path), stdin = stdin })
  local result = started and job:wait(500)
  if result and result.code == 124 then
    return nil, "git command timed out"
  end
  if not result or result.code ~= 0 then
    return nil
  end
  return vim.trim(result.stdout)
end

return M
