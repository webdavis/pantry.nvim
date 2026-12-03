local redraw = require("pantry.search.redraw")
local view = require("pantry.search.view")
local wrap = require("pantry.search.wrap")

local M = {}

local ns = vim.api.nvim_create_namespace("pantry.search.keys")
local group = "pantry.search"
local last_key

M.attach = function(opts)
  vim.on_key(function(key)
    last_key = key
  end, ns)
  vim.api.nvim_create_augroup(group, {})
  vim.api.nvim_create_autocmd("WinScrolled", {
    group = group,
    callback = function()
      for id in pairs(vim.v.event) do
        local win = tonumber(id)
        if win and vim.api.nvim_win_is_valid(win) then
          redraw.check(win, view.of(win, opts), opts, vim.api.nvim__redraw)
        end
      end
    end,
  })
  vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
    group = group,
    callback = function()
      local win = vim.api.nvim_get_current_win()
      local seen = view.of(win, opts)
      if opts.wrap ~= false then
        wrap.follow(win, seen, wrap.travel(last_key, vim.v.searchforward == 1))
      end
      redraw.check(win, seen, opts, vim.api.nvim__redraw)
    end,
  })
end

M.detach = function()
  vim.on_key(nil, ns)
  vim.api.nvim_create_augroup(group, {})
  last_key = nil
end

return M
