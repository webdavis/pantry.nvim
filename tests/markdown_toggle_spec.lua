local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local j = Helpers.jumping()
local eq = t.eq

local cursor = function()
  return n.api.nvim_win_get_cursor(0)
end

local line = function()
  return n.api.nvim_get_current_line()
end

t.describe("markdown toggle", function()
  Helpers.markdown_child()

  t.it("<C-CR> makes a plain line a task and keeps the cursor on its character", function()
    j.open("markdown", { "write tests" })
    n.api.nvim_win_set_cursor(0, { 1, 6 })
    Helpers.type_keys("<C-CR>")
    eq("- [ ] write tests", line())
    eq({ 1, 12 }, cursor())
  end)

  t.it("<C-CR> checks and opens a task", function()
    j.open("markdown", { "- [ ] todo" })
    Helpers.type_keys("<C-CR>")
    eq("- [x] todo", line())
    Helpers.type_keys("<C-CR>")
    eq("- [ ] todo", line())
  end)

  t.it("<C-CR> in insert mode keeps typing where the cursor was", function()
    j.open("markdown", { "- item" })
    Helpers.type_keys("A", "<C-CR>", "!")
    eq("- [ ] item!", line())
    eq("i", n.fn.mode())
  end)

  t.it("<C-CR> in insert mode mid-line keeps the cursor on its character", function()
    j.open("markdown", { "write tests" })
    n.api.nvim_win_set_cursor(0, { 1, 5 })
    Helpers.type_keys("i", "<C-CR>", "!")
    eq("- [ ] write! tests", line())
  end)

  t.it("<C-CR> only toggles in markdown buffers", function()
    j.open("lua", { "write tests" })
    Helpers.type_keys("<C-CR>")
    eq("write tests", line())
  end)

  t.it("<C-CR> set to false stays unmapped", function()
    n.exec_lua([[require("pantry.markdown").setup({ keys = { ["<C-CR>"] = false } })]])
    j.open("markdown", { "write tests" })
    Helpers.type_keys("<C-CR>")
    eq("write tests", line())
  end)
end)
