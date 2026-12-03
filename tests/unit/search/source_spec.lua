local t = require("test.testutil")
local source = require("pantry.search.source")
local eq = t.eq

t.describe("search source", function()
  local state = function(changes)
    local base = { hlsearch = 1, last = "foo", cmdtype = "", cmdline = "", incsearch = true }
    return vim.tbl_extend("force", base, changes or {})
  end

  t.it("the last pattern is active while search highlighting is on", function()
    eq("foo", source.pattern(state(), {}))
    eq(nil, source.pattern(state({ hlsearch = 0 }), {}))
    eq(nil, source.pattern(state({ last = "" }), {}))
  end)

  t.it("a search being typed is taken from Neovim, without its offset", function()
    eq("fo", source.pattern(state({ cmdtype = "/", cmdline = "fo/e", last = "fo" }), {}))
  end)

  t.it("preview = false shows nothing while a search is typed", function()
    local typing = state({ cmdtype = "?", cmdline = "ba", last = "ba" })
    eq(nil, source.pattern(typing, { preview = false }))
    eq("foo", source.pattern(state({ cmdtype = ":", cmdline = "ba" }), { preview = false }))
    eq("foo", source.pattern(state({ cmdtype = "/", cmdline = "" }), { preview = false }))
    eq("foo", source.pattern(state({ cmdtype = "/", cmdline = "ba", incsearch = false }), { preview = false }))
  end)
end)
