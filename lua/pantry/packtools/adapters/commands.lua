local M = {}

local defined = function(name)
  return vim.api.nvim_get_commands({})[name] or vim.api.nvim_buf_get_commands(0, {})[name]
end

local range_of = function(args)
  if args.range == 2 then
    return ("%d,%d"):format(args.line1, args.line2)
  end
  return args.range == 1 and tostring(args.line2) or ""
end

-- The line runs as text, so Neovim parses a bar, a count and a register against the plugin's own command.
local line_of = function(name, args)
  local bang = args.bang and "!" or ""
  return ("%s %s%s%s %s"):format(args.mods, range_of(args), name, bang, args.args)
end

M.add = function(name, on)
  local stand_in = { name = name }
  local wake = function()
    M.remove(stand_in)
    on.load()
    return defined(name) ~= nil
  end
  stand_in.callback = function(args)
    if not wake() then
      return on.missing()
    end
    vim.cmd(line_of(name, args))
  end
  vim.api.nvim_create_user_command(name, stand_in.callback, {
    nargs = "*",
    range = true,
    bang = true,
    complete = function(_, line, at)
      return wake() and vim.fn.getcompletion(line:sub(1, at), "cmdline") or {}
    end,
  })
  return stand_in
end

M.remove = function(stand_in)
  local found = vim.api.nvim_get_commands({})[stand_in.name]
  if found and found.callback == stand_in.callback then
    vim.api.nvim_del_user_command(stand_in.name)
  end
end

M.exists = function(name)
  return vim.fn.exists(":" .. name) == 2
end

return M
