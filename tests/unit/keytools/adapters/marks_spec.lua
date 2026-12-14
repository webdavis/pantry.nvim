local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.marks")
end

local named = function(list, wanted)
  return vim.tbl_filter(function(mark)
    return wanted[mark.name]
  end, list)
end

local buffer_with = function(name, lines)
  local buffer = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_name(buffer, name)
  vim.api.nvim_buf_set_lines(buffer, 0, -1, true, lines)
  return buffer
end

t.describe("keytools marks adapter", function()
  local here, there

  t.before_each(function()
    there = buffer_with("keytools-there.lua", { "one", "two", "three" })
    here = buffer_with("keytools-here.lua", { "first", "  second" })
    vim.api.nvim_set_current_buf(here)
  end)

  t.after_each(function()
    vim.api.nvim_buf_delete(here, { force = true })
    vim.api.nvim_buf_delete(there, { force = true })
    vim.api.nvim_exec_autocmds("SafeState", { group = "matchparen" })
  end)

  t.it("reads each set mark with its line, and the line's text in this file or the file's name", function()
    vim.api.nvim_buf_set_mark(here, "a", 2, 0, {})
    vim.api.nvim_buf_set_mark(here, "C", 1, 0, {})
    vim.api.nvim_buf_set_mark(there, "B", 3, 0, {})

    local list = named(make_sut().list(), { a = true, b = true, B = true, C = true })

    t.eq({
      { name = "a", line = 2, text = "  second" },
      { name = "B", line = 3, file = "keytools-there.lua" },
      { name = "C", line = 1, text = "first" },
    }, list)
  end)
end)
