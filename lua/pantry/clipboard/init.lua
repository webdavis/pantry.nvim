local context = require("pantry.clipboard.context")
local copy = require("pantry.clipboard.copy")
local flash = require("pantry.clipboard.flash")
local health = require("pantry.clipboard.health")
local keys = require("pantry.keys")
local line_flash = require("pantry.line_flash")
local operator = require("pantry.clipboard.operator")
local paste = require("pantry.clipboard.paste")
local registry = require("pantry.clipboard.registry")

local M = {}

local defaults = { keys = {}, flash = true }
local config = defaults
local cursor_draws = function()
  local cursor = vim.api.nvim_get_hl(0, { name = "Cursor", link = false })
  if vim.o.termguicolors then
    return cursor.bg ~= nil or cursor.reverse == true
  end
  return cursor.ctermbg ~= nil or (cursor.cterm or {}).reverse == true
end

local default_highlights = {
  PantryClipboardCopy = function()
    return { link = "IncSearch", default = true }
  end,
  PantryClipboardPaste = function()
    return { link = cursor_draws() and "Cursor" or "DiffAdd", default = true }
  end,
}
local owned_highlights = {}
local flasher = flash.new(vim.api.nvim_create_namespace("pantry.clipboard.flash"), "PantryClipboardCopy", line_flash)
local paste_flasher =
  flash.new(vim.api.nvim_create_namespace("pantry.clipboard.paste"), "PantryClipboardPaste", line_flash)

local flash_paste = function(buf, range)
  paste_flasher.clear()
  paste_flasher.show(buf, range, flash.for_paste(config.flash))
end

local read_highlight = function(group)
  return vim.api.nvim_get_hl(0, { name = group, create = false })
end

-- A colorscheme keeps a default link but drops its default flag.
local still_owned = function(group)
  local owned = owned_highlights[group]
  local current = read_highlight(group)
  return owned ~= nil and (vim.deep_equal(current, owned) or vim.deep_equal(current, { link = owned.link }))
end

local own_highlights = function()
  for group, default in pairs(default_highlights) do
    if still_owned(group) or not next(read_highlight(group)) then
      owned_highlights[group] = default()
      vim.api.nvim_set_hl(0, group, vim.tbl_extend("force", owned_highlights[group], { force = true }))
    end
  end
end

local colors_group = "pantry.clipboard.colors"

local follow_colors = function()
  local id = vim.api.nvim_create_augroup(colors_group, {})
  vim.api.nvim_create_autocmd("ColorScheme", { group = id, callback = own_highlights })
  vim.api.nvim_create_autocmd("OptionSet", { group = id, pattern = "termguicolors", callback = own_highlights })
end

local release_highlights = function()
  pcall(vim.api.nvim_del_augroup_by_name, colors_group)
  for group in pairs(owned_highlights) do
    if still_owned(group) then
      vim.api.nvim_set_hl(0, group, {})
    end
  end
  owned_highlights = {}
end

-- Only a provider that runs a command sets v:shell_error, so a failure left by an earlier system() is cleared first.
-- Looking for the provider can run a failing probe, so that happens before the clearing.
local forget_failure = function()
  vim.fn.has("clipboard")
  if vim.v.shell_error ~= 0 then
    vim.fn.system("")
  end
end

local failure = function()
  if vim.fn.has("clipboard") == 0 then
    return "no clipboard provider"
  elseif vim.v.shell_error ~= 0 then
    return "the clipboard command failed"
  end
end

local deps = {
  write = function(text, regtype)
    forget_failure()
    if vim.fn.has("clipboard") == 1 then
      vim.fn.setreg("+", text, regtype or "")
    end
    local failed = failure()
    if not failed then
      vim.fn.setreg('"', { points_to = "+" })
    end
    return failed
  end,
  notify = function(message, level)
    vim.notify(copy.fit(message, vim.v.echospace), level)
  end,
  flash = function(buf, range)
    flasher.show(buf, range, config.flash)
  end,
  width = function()
    return vim.v.echospace
  end,
}

local read_buffer = function(buf)
  local options = vim.bo[buf]
  return vim.api.nvim_buf_get_lines(buf, 0, -1, false), options.fileformat, options.endofline
end

local read_line = function(buf, row)
  return vim.api.nvim_buf_get_lines(buf, row - 1, row, false)[1]
end

local state = {
  command = function()
    return vim.fn.histget(":", -1)
  end,
  search = function()
    return vim.fn.getreg("/")
  end,
  messages = function()
    return vim.fn.execute("messages")
  end,
  cwd = vim.fn.getcwd,
}

local run = function(found)
  local ctx = context.read()
  ctx.read_buffer = read_buffer
  ctx.read_diagnostics = vim.diagnostic.get
  ctx.read_line = read_line
  ctx.state = state
  copy.run(found, ctx, deps)
  if vim.fn.mode() ~= "n" then
    vim.cmd("normal! \27")
  end
end

M.copy = function(what)
  run(registry.find(what))
end

local operator_deps = {
  notify = deps.notify,
  width = deps.width,
  forget_failure = forget_failure,
  failure = failure,
  flash = function(buf, range)
    flasher.show(buf, range, flash.for_operator(config.flash))
  end,
}

M.operator = function()
  return operator.start(operator_deps)
end

local MODES = { "", "!", "c", "i", "l", "n", "o", "s", "t", "v", "x" }
local keymaps = keys.new()
local enabled = false

local are_modes = function(modes)
  modes = type(modes) == "table" and modes or { modes }
  return vim.islist(modes)
    and #modes > 0
    and vim.iter(modes):all(function(mode)
      return vim.tbl_contains(MODES, mode)
    end)
end

local validate_fields = function(path, opts, allowed)
  for key in pairs(opts) do
    vim.validate(path .. "." .. tostring(key), key, function(field)
      return vim.tbl_contains(allowed, field)
    end, "a known option")
  end
end

local validate_copy = function(path, what)
  vim.validate(path, what, function(value)
    return type(value) == "table" or registry.has(value)
  end, "the name of a copy, a table, or a list of them")
  if type(what) == "table" then
    validate_fields(path, what, { "text", "desc", "mode" })
    vim.validate(path .. ".text", what.text, "function")
    vim.validate(path .. ".desc", what.desc, "string", true)
    vim.validate(
      path .. ".mode",
      what.mode,
      are_modes,
      true,
      "a mapping mode such as n or x, or a nonempty list of them"
    )
  end
end

local validate = function(opts)
  vim.validate("pantry.clipboard", opts, "table")
  validate_fields("pantry.clipboard", opts, { "enabled", "keys", "flash" })
  vim.validate("pantry.clipboard.enabled", opts.enabled, "boolean", true)
  vim.validate("pantry.clipboard.keys", opts.keys, "table", true)
  vim.validate("pantry.clipboard.flash", opts.flash, { "boolean", "table" }, true)
  if type(opts.flash) == "table" then
    validate_fields("pantry.clipboard.flash", opts.flash, { "timeout", "operator", "paste" })
    vim.validate("pantry.clipboard.flash.timeout", opts.flash.timeout, function(timeout)
      return type(timeout) == "number" and timeout >= 0
    end, true, "a nonnegative number")
    vim.validate("pantry.clipboard.flash.operator", opts.flash.operator, "boolean", true)
    vim.validate("pantry.clipboard.flash.paste", opts.flash.paste, "boolean", true)
  end
  for lhs, what in pairs(opts.keys or {}) do
    local path = ("pantry.clipboard.keys[%s]"):format(lhs)
    keys.validate_lhs(path, lhs)
    local listed = registry.listed(what)
    if listed ~= what then
      validate_copy(path, what)
    else
      for index, each in ipairs(listed) do
        validate_copy(("%s[%d]"):format(path, index), each)
      end
      local mode = registry.shared_mode(listed)
      if mode then
        error(("%s: two copies map in mode %s"):format(path, mode), 0)
      end
    end
  end
end

M.setup = function(opts)
  if opts == nil then
    opts = {}
  end
  validate(opts)
  local next_config = vim.tbl_extend("force", defaults, opts)
  local resolved = registry.resolve(next_config.keys)
  M.disable()
  config = next_config
  own_highlights()
  follow_colors()
  for lhs, copies in pairs(resolved) do
    for _, found in ipairs(copies) do
      local desc = found.desc and "clipboard: " .. found.desc
      if found.operator then
        keymaps.map("n", lhs, M.operator, { expr = true, desc = desc })
      else
        keymaps.map(found.mode or "n", lhs, function()
          run(found)
        end, { desc = desc })
      end
    end
  end
  paste.start(flash_paste)
  enabled = true
end

M.disable = function()
  keymaps.unmap()
  operator.cancel()
  flasher.clear()
  paste.stop()
  paste_flasher.clear()
  release_highlights()
  config = defaults
  enabled = false
end

M.is_enabled = function()
  return enabled
end

M.health = function()
  health.new({ health = vim.health, has = vim.fn.has, exists = vim.fn.exists })(enabled)
end

return M
