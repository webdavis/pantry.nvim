local t = require("test.testutil")
local eq = t.eq

t.describe("foyer start", function()
  local is_bare = function(state)
    local bare = { arguments = 0, name = "", lines = { "" }, stdin = false, reason = "normal" }
    return require("pantry.foyer.start").is_bare(vim.tbl_extend("force", bare, state))
  end

  t.it("a start with nothing to edit is bare", function()
    eq(true, is_bare({}))
  end)

  t.it("a start with file arguments is not bare", function()
    eq(false, is_bare({ arguments = 1 }))
  end)

  t.it("a start in a named buffer is not bare", function()
    eq(false, is_bare({ name = "/tmp/note.txt" }))
  end)

  t.it("a start in a buffer with text is not bare", function()
    eq(false, is_bare({ lines = { "text" } }))
    eq(false, is_bare({ lines = { "", "" } }))
  end)

  t.it("a start with piped input is not bare", function()
    eq(false, is_bare({ stdin = true }))
  end)

  t.it("a start by :restart is not bare, because the session comes back", function()
    eq(false, is_bare({ reason = "restart" }))
    eq(true, is_bare({ reason = "restart!" }))
  end)
end)
