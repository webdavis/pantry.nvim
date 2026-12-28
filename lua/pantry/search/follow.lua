local cursor_of = require("pantry.search.cursor")
local motion = require("pantry.search.wrap")
local work_window = require("pantry.work_window")

local M = {}

local ns = vim.api.nvim_create_namespace("pantry.search.keys")
local group = "pantry.search"

M.new = function(view_of, redraw, wrap, invalidate_native, dialect)
  local follow = {}

  local last_key, attached

  follow.attach = function(opts)
    attached = true
    vim.on_key(function(key)
      last_key = key
      if (key == "*" or key == "#") and vim.fn.mode() == "n" then
        invalidate_native()
      end
    end, ns)
    vim.api.nvim_create_augroup(group, {})
    vim.api.nvim_create_autocmd("OptionSet", {
      group = group,
      pattern = "magic",
      callback = dialect.magic_changed,
    })
    vim.api.nvim_create_autocmd("CmdlineLeave", {
      group = group,
      callback = function(event)
        if (event.file == "/" or event.file == "?") and not vim.v.event.abort then
          invalidate_native()
          dialect.accepted_search()
        end
      end,
    })
    if opts.wrap_notice ~= false then
      vim.api.nvim_create_autocmd("SearchWrapped", {
        group = group,
        callback = function()
          local travel = motion.travel(last_key, vim.v.searchforward == 1)
          if not travel then
            return
          end
          local win, buf = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
          local from, count = cursor_of(win), vim.v.count1
          -- Neovim applies the search offset and moves the cursor after this event.
          vim.schedule(function()
            if not attached or win ~= vim.api.nvim_get_current_win() or buf ~= vim.api.nvim_get_current_buf() then
              return
            end
            local to = cursor_of(win)
            if count <= 1 and from.row == to.row and from.col == to.col then
              return
            end
            local seen = view_of(win, opts)
            wrap.announce(buf, motion.landing(seen, to), travel == "down" and "top" or "bottom")
          end)
        end,
      })
    end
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
    work_window.enter()
    vim.api.nvim_create_autocmd("WinEnter", { group = group, callback = work_window.enter })
    vim.api.nvim_create_autocmd({ "WinEnter", "TermEnter", "TermLeave" }, {
      group = group,
      callback = function()
        for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
          if vim.bo[vim.api.nvim_win_get_buf(win)].buftype == "terminal" then
            redraw(win, view_of(win, opts), opts)
          end
        end
      end,
    })
    vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "InsertLeave" }, {
      group = group,
      callback = function()
        local win = vim.api.nvim_get_current_win()
        local seen = view_of(win, opts)
        redraw(win, seen, opts)
      end,
    })
  end

  follow.detach = function()
    vim.on_key(nil, ns)
    pcall(vim.api.nvim_del_augroup_by_name, group)
    last_key, attached = nil, false
  end

  return follow
end

return M
