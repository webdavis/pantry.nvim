local t = require("test.testutil")
local n = require("test.functional.testnvim")()

local Helpers = { n = n }

Helpers.new_child = function(setup_code)
  t.before_each(function()
    n.clear({ args = { "-u", "scripts/minimal_init.lua" } })
    if setup_code then
      n.exec_lua(setup_code)
    end
  end)
end

Helpers.type_keys = function(...)
  for _, key in ipairs({ ... }) do
    if not n.api.nvim_get_mode().blocking then
      n.api.nvim_set_vvar("errmsg", "")
    end
    n.api.nvim_input(key)
    if not n.api.nvim_get_mode().blocking and n.api.nvim_get_vvar("errmsg") ~= "" then
      error(n.api.nvim_get_vvar("errmsg"), 2)
    end
  end
end

Helpers.rsi_child = function()
  return Helpers.new_child([[require("pantry.rsi").setup()]])
end

Helpers.editing = function()
  return {
    lines = function(lines)
      n.api.nvim_buf_set_lines(0, 0, -1, false, lines)
    end,
    buffer = function()
      return n.api.nvim_buf_get_lines(0, 0, -1, false)
    end,
    line = function()
      return n.api.nvim_get_current_line()
    end,
    cmdline = function()
      return { n.fn.getcmdline(), n.fn.getcmdpos() }
    end,
    open_menu = function()
      n.exec_lua([[package.loaded["blink.cmp"] = { is_visible = function() return true end }]])
    end,
  }
end

Helpers.screen = function()
  local rows = function()
    n.command("redraw")
    return n.exec_lua([[
      local rows = {}
      for row = 1, vim.o.lines do
        rows[row] = {}
        for col = 1, vim.o.columns do
          rows[row][col] = vim.fn.screenstring(row, col)
        end
      end
      return rows
    ]])
  end
  return {
    cell = function(row, col)
      return rows()[row][col]
    end,
    line = function(row)
      return vim.trim(table.concat(rows()[row]))
    end,
  }
end

Helpers.jumps_child = function()
  return Helpers.new_child([[require("pantry.jumps").setup()]])
end

Helpers.markdown_child = function()
  return Helpers.new_child([[require("pantry.markdown").setup()]])
end

Helpers.jumping = function()
  local j = {}
  j.open = function(filetype, lines)
    n.api.nvim_buf_set_lines(0, 0, -1, false, lines)
    n.api.nvim_set_option_value("filetype", filetype, { buf = 0 })
  end
  j.at = function(row)
    n.api.nvim_win_set_cursor(0, { row, 0 })
  end
  j.press = function(...)
    Helpers.type_keys(...)
    return n.api.nvim_win_get_cursor(0)[1]
  end
  return j
end

Helpers.focusing = function()
  local f = {}
  f.open = function(filetype, lines)
    n.api.nvim_buf_set_lines(0, 0, -1, false, lines)
    n.api.nvim_set_option_value("filetype", filetype, { buf = 0 })
    n.command("syntax off")
    n.exec_lua("vim.treesitter.stop()")
  end
  f.at = function(row)
    n.api.nvim_win_set_cursor(0, { row, 0 })
  end
  f.call = function(name)
    n.exec_lua(('require("pantry.focus").%s()'):format(name))
  end
  f.lit = function()
    n.command("redraw")
    return n.exec_lua([[
      local rows = {}
      for row = 1, vim.api.nvim_buf_line_count(0) do
        if vim.fn.screenattr(row, 1) == vim.fn.screenattr(row, vim.o.columns) then
          table.insert(rows, row)
        end
      end
      return rows
    ]])
  end
  return f
end

Helpers.messaging = function()
  local m = {}
  m.with_ui = function()
    n.exec_lua([[vim.api.nvim_list_uis = function() return { {} } end]])
  end
  m.setup = function(opts)
    opts = vim.tbl_extend("keep", opts or {}, { keys = { ["<leader>nh"] = "history" } })
    n.exec_lua("require('pantry').setup({ messages = ... })", opts)
  end
  m.history = function()
    Helpers.type_keys("<Bslash>nh")
    return n.api.nvim_buf_get_lines(0, 0, -1, false)
  end
  return m
end

Helpers.saving = function(jar)
  jar = jar or "autosave"
  local s = {}
  s.setup = function(opts)
    n.exec_lua(
      [[
      _G.notices = {}
      vim.notify = function(message)
        table.insert(_G.notices, message)
      end
      local jar, opts = ...
      require("pantry").setup({ [jar] = opts })
    ]],
      jar,
      opts or {}
    )
  end
  s.folder = function()
    local path = n.fn.tempname()
    n.fn.mkdir(path, "p")
    return n.fn.resolve(path)
  end
  s.file = function(folder, name, lines)
    local path = folder .. "/" .. name
    n.fn.writefile(lines or { "on disk" }, path)
    return path
  end
  s.open = function(path)
    n.command("edit " .. n.fn.fnameescape(path))
  end
  s.change = function(lines)
    n.api.nvim_buf_set_lines(0, 0, -1, false, lines or { "changed" })
  end
  s.changed_file = function(name, lines)
    local path = s.file(s.folder(), name or "note.txt", lines)
    s.open(path)
    s.change()
    return path
  end
  s.leave = function()
    n.command("enew")
  end
  s.lose_focus = function()
    n.command("doautocmd FocusLost")
  end
  s.edit = function()
    n.command("doautocmd TextChanged")
  end
  s.wait = function()
    n.exec_lua("vim.wait(150)")
  end
  s.on_disk = function(path)
    return n.fn.readfile(path)
  end
  s.notices = function()
    return n.exec_lua("return _G.notices")
  end
  s.call = function(name)
    n.exec_lua(('require("pantry.%s").%s()'):format(jar, name))
  end
  s.status = function()
    return n.exec_lua([[return require("pantry.autosave").status()]])
  end
  return s
end

return Helpers
