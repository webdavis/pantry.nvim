local folder = require("pantry.jumps.core.folder")

local M = {}

local files_in = function(dir)
  local names = {}
  for name, kind in vim.fs.dir(dir) do
    if kind == "file" or (kind == "link" and vim.fn.isdirectory(vim.fs.joinpath(dir, name)) == 0) then
      table.insert(names, name)
    end
  end
  return names
end

local ignored_by_git = function(dir, names)
  local ignored = {}
  local started, git = pcall(
    vim.system,
    { "git", "-C", dir, "check-ignore", "--stdin" },
    { stdin = table.concat(names, "\n") }
  )
  if not started then
    return ignored
  end
  local result = git:wait()
  if result.code == 0 then
    for line in vim.gsplit(result.stdout, "\n", { trimempty = true }) do
      ignored[line] = true
    end
  end
  return ignored
end

-- The cut is in the middle, so the position, the end of a path and "(last file)" stay.
local fit = function(text, room)
  local count = vim.fn.strchars(text)
  local shown, kept = text, count
  while vim.api.nvim_strwidth(shown) > room and kept > 0 do
    kept = kept - 1
    local head = math.ceil(kept / 2)
    shown = vim.fn.strcharpart(text, 0, head) .. "…" .. vim.fn.strcharpart(text, count - kept + head)
  end
  return shown
end

local echo = function(text)
  vim.api.nvim_echo({ { fit(text, vim.v.echospace) } }, false, {})
end

M.move = function(direction, count)
  local path = vim.api.nvim_buf_get_name(0)
  local dir = path ~= "" and vim.fs.dirname(path) or vim.fn.getcwd()
  local current = path ~= "" and vim.fs.basename(path) or ""
  local found = files_in(dir)
  local name, message = folder.destination(found, current, ignored_by_git(dir, found), direction * count)
  if name then
    vim.cmd.edit(vim.fn.fnameescape(vim.fs.joinpath(dir, name)))
  end
  echo(message or folder.empty_message(vim.fn.fnamemodify(dir, ":~")))
end

return M
