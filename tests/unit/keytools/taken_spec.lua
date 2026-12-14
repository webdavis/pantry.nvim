local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.taken")
end

local LINES = { "local function f()", "  return call(a, b)", "end" }

local scratch = function(lines, cursor)
  local buffer = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_set_current_buf(buffer)
  vim.api.nvim_buf_set_lines(buffer, 0, -1, false, lines or LINES)
  vim.api.nvim_win_set_cursor(0, cursor or { 2, 15 })
  return buffer
end

local own = function(keys)
  return { mode = "o", keys = keys }
end

t.describe("keytools taken adapter", function()
  local buffer

  t.after_each(function()
    vim.api.nvim_buf_delete(buffer, { force = true })
    vim.api.nvim_exec_autocmds("SafeState", { group = "matchparen" })
  end)

  t.it("answers the text a built-in text object would take at the cursor", function()
    buffer = scratch()

    t.eq("a, b", make_sut().of(own({ "i", "(" })))
  end)
end)
