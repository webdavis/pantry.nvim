local provider = require("pantry.linelimit.provider")
local window = require("pantry.linelimit.window")
local work_window = require("pantry.work_window")
local strings = require("pantry.validate").strings

local M = {}

local defaults = { near = 10, filetypes = {}, skip = { "help", "qf", "man", "terminal", "prompt" } }
local config = defaults
local on = false

local define_highlights = function()
  vim.api.nvim_set_hl(0, "PantryLineLimit", { link = "NonText", default = true })
  vim.api.nvim_set_hl(0, "PantryLineLimitOver", { link = "DiagnosticVirtualTextWarn", default = true })
end

local group = "pantry.linelimit"

local watch_colorcolumn = function()
  local id = vim.api.nvim_create_augroup(group, {})
  vim.api.nvim_create_autocmd({ "BufWinEnter", "VimEnter" }, {
    group = id,
    callback = function()
      window.hide_colorcolumn(vim.api.nvim_get_current_win(), config)
    end,
  })
  vim.api.nvim_create_autocmd("OptionSet", {
    group = id,
    pattern = "colorcolumn",
    callback = function()
      local win = vim.api.nvim_get_current_win()
      if vim.v.option_new == "" then
        window.forget_colorcolumn(win)
      else
        window.hide_colorcolumn(win, config)
      end
    end,
  })
  vim.api.nvim_create_autocmd("WinNew", {
    group = id,
    callback = function()
      window.copy_colorcolumn(vim.fn.win_getid(vim.fn.winnr("#")), vim.api.nvim_get_current_win())
    end,
  })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = id,
    callback = define_highlights,
  })
  vim.api.nvim_create_autocmd("WinEnter", {
    group = id,
    callback = function()
      work_window.enter()
      if vim.api.nvim_win_get_config(0).relative ~= "" then
        vim.api.nvim__redraw({ win = 0, valid = false })
      end
    end,
  })
end

M.is_enabled = function()
  return on
end

M.enable = function()
  on = true
  work_window.enter()
  provider.attach(config)
  watch_colorcolumn()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    window.hide_colorcolumn(win, config)
  end
end

M.disable = function()
  on = false
  provider.detach()
  vim.api.nvim_create_augroup(group, {})
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    window.restore_colorcolumn(win)
  end
end

local columns = function(value)
  return type(value) == "number" and value >= 0 and value % 1 == 0
end

local validate = function(opts)
  vim.validate("pantry.linelimit", opts, "table", true)
  opts = opts or {}
  vim.validate("pantry.linelimit.near", opts.near, columns, true, "a whole number, 0 or more")
  vim.validate("pantry.linelimit.filetypes", opts.filetypes, "table", true)
  for filetype, limit in pairs(opts.filetypes or {}) do
    vim.validate("pantry.linelimit.filetypes", filetype, "string", false, "filetype names")
    vim.validate("pantry.linelimit.filetypes." .. filetype, limit, function(value)
      return columns(value) and value > 0
    end, false, "a whole number above 0")
  end
  vim.validate("pantry.linelimit.skip", opts.skip, strings, true, "a list of filetypes")
  vim.validate("pantry.linelimit.enabled", opts.enabled, "boolean", true)
end

M.setup = function(opts)
  validate(opts)
  config = vim.tbl_extend("force", defaults, opts or {})
  M.disable()
  define_highlights()
  if config.enabled ~= false then
    M.enable()
  end
end

return M
