local motion = require("pantry.search.wrap")

local M = {}

local ns = vim.api.nvim_create_namespace("pantry.search.keys")
local group = "pantry.search"

M.new = function(view_of, redraw, wrap)
  local follow = {}

  local last_key

  follow.attach = function(opts)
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
            redraw(win, view_of(win, opts), opts)
          end
        end
      end,
    })
    vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
      group = group,
      callback = function()
        local win = vim.api.nvim_get_current_win()
        local seen = view_of(win, opts)
        if opts.wrap ~= false then
          wrap.follow(win, seen, motion.travel(last_key, vim.v.searchforward == 1), vim.v.count1)
        end
        redraw(win, seen, opts)
      end,
    })
  end

  follow.detach = function()
    vim.on_key(nil, ns)
    vim.api.nvim_create_augroup(group, {})
    last_key = nil
  end

  return follow
end

return M
