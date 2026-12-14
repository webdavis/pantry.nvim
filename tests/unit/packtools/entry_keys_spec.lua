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

    t.eq({
      {
        { lhs = "p", rhs = "<Plug>(YankyPutAfter)", mode = { "n", "x" }, desc = "Put after" },
        { lhs = "<leader>p", rhs = put, mode = { "n" }, silent = true, nowait = true, expr = false },
      },
      {},
    }, checked({
      { "p", "<Plug>(YankyPutAfter)", mode = { "n", "x" }, desc = "Put after" },
      { "<leader>p", put, silent = true, nowait = true, expr = false },
    }))
  end)
end)
