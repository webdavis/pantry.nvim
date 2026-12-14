local M = {}

local finish = function(done)
  return function(result)
    local output = vim.trim((result.stdout or "") .. (result.stderr or ""))
    vim.schedule(function()
      done(result.code == 0, output)
    end)
  end
end

M.run = function(build, plugin, done)
  if type(build) == "function" then
    local ok, wrong = pcall(build, plugin)
    done(ok, ok and "" or tostring(wrong))
    return
  end
  local argv = type(build) == "string" and { vim.o.shell, vim.o.shellcmdflag, build } or build
  local ok, wrong = pcall(vim.system, argv, { cwd = plugin.path, text = true }, finish(done))
  if not ok then
    done(false, tostring(wrong))
  end
end

return M
