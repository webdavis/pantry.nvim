local t = require("test.testutil")

local M = {}

local owned = {}

local switch_buffer = function(buf)
  vim.cmd.buffer({ args = { tostring(buf) }, mods = { keepalt = true, hide = true, noautocmd = true } })
end

M.buffer = function(lines, cursor)
  local buf = vim.api.nvim_create_buf(false, false)
  owned[#owned + 1] = buf
  switch_buffer(buf)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.api.nvim_win_set_cursor(0, cursor or { 1, 0 })
  return buf
end

M.wipe_buffers_after_each = function()
  local previous, view
  t.before_each(function()
    previous, view = vim.api.nvim_get_current_buf(), vim.fn.winsaveview()
  end)
  t.after_each(function()
    vim.cmd("normal! \27")
    switch_buffer(previous)
    vim.fn.winrestview(view)
    for _, buf in ipairs(owned) do
      vim.api.nvim_buf_delete(buf, { force = true })
    end
    owned = {}
  end)
end

M.copying = function()
  local Helpers = require("tests.helpers")
  local n = Helpers.n
  local c = {}
  c.new_child = function()
    Helpers.new_child([[
      _G.clip = { lines = { "PREVIOUS" }, regtype = "v" }
      local copy = function(lines, regtype)
        _G.clip = { lines = lines, regtype = regtype }
      end
      local paste = function()
        return { _G.clip.lines, _G.clip.regtype }
      end
      vim.g.clipboard = {
        name = "memory",
        copy = { ["+"] = copy, ["*"] = copy },
        paste = { ["+"] = paste, ["*"] = paste },
        cache_enabled = 0,
      }
      _G.notices = {}
      vim.notify = function(message, level)
        table.insert(_G.notices, { message = message, level = level })
      end
    ]])
  end
  c.setup = function(opts_source)
    n.exec_lua(("require('pantry').setup({ clipboard = %s })"):format(opts_source or "{}"))
  end
  c.open = function(lines, cursor)
    n.api.nvim_buf_set_lines(0, 0, -1, false, lines)
    n.api.nvim_win_set_cursor(0, cursor or { 1, 0 })
  end
  c.press = function(...)
    for _, keys in ipairs({ ... }) do
      Helpers.type_keys((keys:gsub("<leader>", "<Bslash>")))
    end
  end
  c.text = function()
    return table.concat(n.exec_lua("return _G.clip.lines"), "\n")
  end
  c.regtype = function()
    return n.exec_lua("return _G.clip.regtype")
  end
  c.notices = function()
    return n.exec_lua("return _G.notices")
  end
  c.flash_screen = function()
    local Screen = require("test.functional.ui.screen")
    local screen = Screen.new(24, 6)
    screen:set_default_attr_ids({ [98] = { background = 0x654321 }, [99] = { background = 0x123456 } })
    n.api.nvim_set_hl(0, "PantryClipboardCopy", { bg = 0x123456 })
    n.api.nvim_set_hl(0, "PantryClipboardPaste", { bg = 0x654321 })
    return screen
  end
  c.map_operator = function(lhs)
    n.exec_lua([[vim.keymap.set("n", ..., require("pantry.clipboard").operator, { expr = true })]], lhs)
  end
  return c
end

return M
