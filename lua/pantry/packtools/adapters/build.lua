local M = {}

local finish = function(done)
  return function(result)
    local output = vim.trim((result.stdout or "") .. (result.stderr or ""))
    vim.schedule(function()
      done({ code = result.code, signal = result.signal, output = output })
    end)
  end
end

-- vim.pack waits for installs inside the init file, where scheduled work runs before plugin files are read.
M.after_init = function(run)
  if vim.v.vim_did_init == 1 then
    vim.schedule(run)
    return
  end
  vim.defer_fn(function()
    M.after_init(run)
  end, 10)
end

M.run = function(build, plugin, done)
  if type(build) == "function" then
    local ok, wrong = pcall(build, plugin)
    done({ code = ok and 0 or 1, output = ok and "" or tostring(wrong) })
    return
  end
  local argv = type(build) == "string" and { vim.o.shell, vim.o.shellcmdflag, build } or build
  local ok, wrong = pcall(vim.system, argv, { cwd = plugin.path, text = true }, finish(done))
  if not ok then
    done({ code = 1, output = tostring(wrong) })
  end
end

return M
