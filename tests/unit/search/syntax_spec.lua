local t = require("test.testutil")
local syntax = require("pantry.search.scope.syntax")
local eq = t.eq

t.describe("search syntax", function()
  t.after_each(function()
    vim.cmd("silent! %bwipeout!")
  end)

  t.it("a match is in a comment, in a string or in code by its captures", function()
    eq("comments", syntax.kind({ "comment", "spell" }))
    eq("comments", syntax.kind({ "comment.documentation" }))
    eq("strings", syntax.kind({ "string" }))
    eq("strings", syntax.kind({ "string.escape" }))
    eq("code", syntax.kind({ "variable", "function.call" }))
    eq("code", syntax.kind({}))
  end)

  t.it("the setting cycles through code, comments, strings and all", function()
    eq("code", syntax.after("all"))
    eq("comments", syntax.after("code"))
    eq("strings", syntax.after("comments"))
    eq("all", syntax.after("strings"))
  end)

  t.it("keep() leaves only the matches of the chosen kind", function()
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "local foo = 'foo' -- foo" })
    vim.treesitter.start(buf, "lua")
    local found = {
      { row = 0, col = 6, end_col = 9 },
      { row = 0, col = 13, end_col = 16 },
      { row = 0, col = 21, end_col = 24 },
    }
    eq({ found[1] }, syntax.keep(buf, found, "code"))
    eq({ found[2] }, syntax.keep(buf, found, "strings"))
    eq({ found[3] }, syntax.keep(buf, found, "comments"))
    eq(true, rawequal(syntax.keep(buf, found, "all"), found))
  end)
end)
