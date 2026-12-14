local between = require("pantry.clipboard.range").between
local repo = require("pantry.clipboard.repo")

local M = {}

local regtypes = { v = "v", V = "V", ["\22"] = "b" }

-- getregion ends a block at the cursor column unless its type carries a width.
local region_type = function(mode, lines)
  if mode ~= "\22" or vim.fn.getcurpos()[5] ~= vim.v.maxcol then
    return mode
  end
  local width = 0
  for _, line in ipairs(lines) do
    width = math.max(width, vim.fn.strdisplaywidth(line))
  end
  return mode .. width
end

local object = function(keys)
  local borrowed, unnamed = vim.fn.getreginfo("z"), vim.fn.getreginfo('"').points_to
  local view = vim.fn.winsaveview()
  local first, last = vim.fn.getpos("'["), vim.fn.getpos("']")
  vim.fn.setreg("z", "")
  -- Only a yank resolves a text object, and it must not fire TextYankPost.
  vim.cmd('silent! noautocmd normal! "zy' .. keys)
  local text = vim.fn.getreg("z")
  local range = between(vim.fn.getpos("'["), vim.fn.getpos("']"), vim.fn.getregtype("z"))
  vim.fn.setreg("z", borrowed)
  vim.fn.setreg('"', { points_to = unnamed })
  vim.fn.setpos("'[", first)
  vim.fn.setpos("']", last)
  vim.fn.winrestview(view)
  if text == "" then
    return nil
  end
  return text, range
end

local file_buftypes = { [""] = true, help = true }

M.read = function(host)
  host = vim.tbl_extend("force", { realpath = vim.uv.fs_realpath, system = vim.system }, host or {})
  local buf = vim.api.nvim_get_current_buf()
  local cursor = vim.api.nvim_win_get_cursor(0)
  local path = file_buftypes[vim.bo[buf].buftype] and vim.api.nvim_buf_get_name(buf) or ""
  local real_path = host.realpath(path) or path
  local ctx = {
    buf = buf,
    path = path,
    real_path = real_path,
    cursor = cursor,
    count = vim.v.count,
    modified = vim.bo[buf].modified,
    first_line = cursor[1],
    last_line = cursor[1],
    object = object,
    git = function(args, stdin)
      return repo.git(real_path, args, stdin, host.system)
    end,
  }
  local mode = vim.fn.mode()
  if regtypes[mode] then
    local from, to = vim.fn.getpos("v"), vim.fn.getpos(".")
    ctx.first_line, ctx.last_line = math.min(from[2], to[2]), math.max(from[2], to[2])
    local lines = vim.api.nvim_buf_get_lines(buf, ctx.first_line - 1, ctx.last_line, false)
    local kind = region_type(mode, lines)
    ctx.selection = table.concat(vim.fn.getregion(from, to, { type = kind }), "\n")
    ctx.regtype = regtypes[mode]
    ctx.range = between(from, to, kind)
    ctx.range.exclusive = vim.o.selection == "exclusive" or nil
  end
  return ctx
end

return M
