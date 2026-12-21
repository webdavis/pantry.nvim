local list_diff = require("pantry.packtools.core.list_diff")

local M = {}

local group = "pantry.packtools.list_watch"
local reader = vim.fs.joinpath(vim.fs.dirname(debug.getinfo(1, "S").source:sub(2)), "read_list.lua")

local told = function(file, running)
  return function(done)
    local ok, saved = pcall(vim.json.decode, done.stdout or "")
    local line
    if not ok or saved.error then
      line = list_diff.unreadable(file, ok and saved.error or done.stderr)
    else
      local before = vim.json.decode(vim.json.encode(list_diff.readable(running)))
      line = list_diff.notice(list_diff.diff(before, saved), file)
    end
    if line then
      vim.schedule(function()
        vim.notify("packtools: " .. line, vim.log.levels.WARN)
      end)
    end
  end
end

M.start = function(file, running)
  local path = vim.fs.abspath(vim.fs.normalize(file))
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = vim.api.nvim_create_augroup(group, {}),
    pattern = vim.uv.fs_realpath(path) or path,
    callback = function()
      vim.system({ vim.v.progpath, "--clean", "--headless", "-l", reader, path }, { text = true }, told(path, running))
    end,
  })
end

M.stop = function()
  pcall(vim.api.nvim_del_augroup_by_name, group)
end

return M
