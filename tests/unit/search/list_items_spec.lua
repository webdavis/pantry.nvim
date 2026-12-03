local t = require("test.testutil")
local items = require("pantry.search.list.items")
local eq = t.eq

t.describe("search list items", function()
  t.after_each(function()
    vim.cmd("silent! %bwipeout!")
  end)

  local file = function(name, lines)
    local buf = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_buf_set_name(buf, vim.fn.getcwd() .. "/" .. name)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    return buf
  end

  t.it("one buffer gives one group with its matches and lines", function()
    local buf = file("lib/a.lua", { "x", "foo foo" })
    eq({
      {
        buf = buf,
        name = "lib/a.lua",
        lines = { "x", "foo foo" },
        matches = { { row = 1, col = 0, end_col = 3 }, { row = 1, col = 4, end_col = 7 } },
      },
    }, items.groups("foo", { buf }))
  end)

  t.it("every listed buffer that has a match gives a group", function()
    local a = file("a.lua", { "foo" })
    file("b.lua", { "bar" })
    local c = file("c.lua", { "x", "foo" })
    vim.api.nvim_create_buf(false, true)
    local groups = items.groups("foo", items.listed())
    eq(
      { { a, "a.lua" }, { c, "c.lua" } },
      vim.tbl_map(function(group)
        return { group.buf, group.name }
      end, groups)
    )
  end)
end)
