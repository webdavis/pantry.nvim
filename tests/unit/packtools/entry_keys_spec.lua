local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.core.entry")
end

local checked = function(keys)
  local normal, found = make_sut().check({ src = "gbprod/yanky.nvim", keys = keys }, 1)
  return { normal.keys, found }
end

t.describe("packtools entry keys", function()
  t.it("keeps each key with its options, in normal mode unless it names another", function()
    local put = function() end

    t.eq(
      {
        {
          { lhs = "p", rhs = "<Plug>(YankyPutAfter)", mode = { "n", "x" }, desc = "Put after" },
          { lhs = "<leader>p", rhs = put, mode = { "n" }, silent = true, nowait = true, expr = false },
        },
        {},
      },
      checked({
        { "p", "<Plug>(YankyPutAfter)", mode = { "n", "x" }, desc = "Put after" },
        { "<leader>p", put, silent = true, nowait = true, expr = false },
      })
    )
  end)

  t.it("refuses each bad key by its place and keeps the good ones", function()
    local problem = function(message)
      return { plugin = "yanky.nvim", field = "keys", message = message }
    end

    t.eq(
      {
        { { lhs = "p", rhs = "<Plug>(YankyPutAfter)", mode = { "n" } } },
        {
          problem("key 1 must be a table"),
          problem("key 2 needs keys as its first item"),
          problem("key 3 needs a function or text as its second item"),
          problem("key 4 has a mode that is not text or a list of text"),
          problem("key 5 has a desc that is not text"),
          problem("key 6 has a silent that is not true or false"),
          problem("key 7 has an unknown field buffer"),
        },
      },
      checked({
        "p",
        { "", "x" },
        { "p" },
        { "p", "x", mode = 1 },
        { "p", "x", desc = true },
        { "p", "x", silent = "yes" },
        { "p", "x", buffer = 0 },
        { "p", "<Plug>(YankyPutAfter)" },
      })
    )
  end)

  t.it("refuses keys that are not a list", function()
    t.eq({ nil, { { plugin = "yanky.nvim", field = "keys", message = "must be a list of keys" } } }, checked("p"))
  end)

  t.it("refuses expr on a key whose rhs is text", function()
    t.eq(
      { {}, { { plugin = "yanky.nvim", field = "keys", message = "key 1 has expr, which needs a function" } } },
      checked({ { ",q", "v:count == 0 ? 'gj' : 'j'", expr = true } })
    )
  end)
end)
