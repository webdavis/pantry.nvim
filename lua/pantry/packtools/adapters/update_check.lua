local json_file = require("pantry.packtools.adapters.json_file")
local updates_count = require("pantry.packtools.core.updates_count")

local child = [[
vim.opt.runtimepath:prepend(arg[1])
local pending = require("pantry.packtools.core.breaking").pending({
  commits = require("pantry.packtools.adapters.commits"),
})
io.stdout:write(vim.json.encode(pending()))
]]

local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":h:h:h:h:h")

local path = function()
  return vim.fn.stdpath("state") .. "/packtools/update_check.json"
end

local M = {}

local known

M.read = function()
  known = known or json_file(path())
  return known
end

local write = function(state)
  local file = path()
  vim.fn.mkdir(vim.fs.dirname(file), "p")
  vim.fn.writefile({ vim.json.encode(state) }, file .. ".part")
  assert(vim.uv.fs_rename(file .. ".part", file))
  known = state
end

local finished = function(script, done)
  vim.fn.delete(script)
  local ok, rows = pcall(vim.json.decode, done.stdout or "")
  if done.code == 0 and ok and type(rows) == "table" then
    write({ checked = os.time(), count = updates_count.count(rows) })
  end
  vim.api.nvim_exec_autocmds("User", { pattern = "PacktoolsUpdatesCount" })
end

M.start = function(mode)
  if not updates_count.due(M.read().checked, os.time(), mode) then
    return
  end
  local script = vim.fn.tempname() .. ".lua"
  vim.fn.writefile(vim.split(child, "\n"), script)
  vim.system({ vim.v.progpath, "--clean", "--headless", "-l", script, root }, { text = true }, function(done)
    vim.schedule(function()
      finished(script, done)
    end)
  end)
end

M.after_first_screen = function(mode)
  local later = function()
    vim.schedule(function()
      M.start(mode)
    end)
  end
  if vim.v.vim_did_enter == 1 and #vim.api.nvim_list_uis() > 0 then
    return later()
  end
  local group = vim.api.nvim_create_augroup("pantry.packtools.update_check", {})
  vim.api.nvim_create_autocmd("UIEnter", { group = group, once = true, callback = later })
end

M.stop = function()
  pcall(vim.api.nvim_del_augroup_by_name, "pantry.packtools.update_check")
end

return M
