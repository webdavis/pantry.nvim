local t = require("test.testutil")
local syntax = require("pantry.search.scope.syntax")
local buffer = require("tests.helpers.search").buffer
local eq = t.eq

t.describe("search syntax", function()
  local lua_buffer = function(lines)
    local buf = buffer(lines)
    vim.treesitter.start(buf, "lua")
    vim.treesitter.get_parser(buf):parse()
    return buf
  end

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
    local buf = lua_buffer({ "local foo = 'foo' -- foo" })
    local found = {
      { row = 0, col = 6, end_col = 9 },
      { row = 0, col = 13, end_col = 16 },
      { row = 0, col = 21, end_col = 24 },
    }
    eq({ found[1] }, syntax.keep(buf, found, "code"))
    eq({ found[2] }, syntax.keep(buf, found, "strings"))
    eq({ found[3] }, syntax.keep(buf, found, "comments"))
    eq(found, syntax.keep(buf, found, "all"))
  end)

  t.it("keep() looks at matches a hundred at a time and stops once its time budget is spent", function()
    local buf = lua_buffer(vim.split(("-- foo\n"):rep(150), "\n", { trimempty = true }))
    local found = {}
    for row = 0, 149 do
      found[row + 1] = { row = row, col = 3, end_col = 6 }
    end

    local kept = syntax.keep(buf, found, "comments", function()
      return true
    end)

    eq({ 100, 100 }, { #kept, kept.scanned })
  end)

  t.it("reads captures with get_captures() where Neovim has it, and with get_captures_at_pos() before", function()
    local asked = {}
    local newer = {
      get_captures = function(buf, pos)
        table.insert(asked, { "get_captures", buf, pos })
        return { { capture = "comment" } }
      end,
      get_captures_at_pos = function() end,
    }
    local older = {
      get_captures_at_pos = function(buf, row, col)
        table.insert(asked, { "get_captures_at_pos", buf, row, col })
        return { { capture = "string" } }
      end,
    }

    local now = syntax.captures(newer)(3, { row = 1, col = 2 })
    local before = syntax.captures(older)(3, { row = 1, col = 2 })

    eq({ { "comment" }, { "string" } }, { now, before })
    eq({ { "get_captures", 3, { 1, 2 } }, { "get_captures_at_pos", 3, 1, 2 } }, asked)
  end)
end)
