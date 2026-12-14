local t = require("test.testutil")

local make_sut = function(suggestions)
  return require("pantry.keytools.core.values").new({
    suggestions = function()
      return suggestions
    end,
  })
end

t.describe("keytools live value choices", function()
  t.it("offers the spelling suggestions after z= as numbered rows that apply the one chosen", function()
    local values = make_sut({ "quick", "quirk" })

    local choices = values.choices("n", { "z", "=" })

    t.eq({
      { key = "1", kind = "mapping", desc = "quick", feed = { "1", "z", "=" } },
      { key = "2", kind = "mapping", desc = "quirk", feed = { "2", "z", "=" } },
    }, choices)
  end)

  t.it("offers nothing when the word under the cursor is spelled right, so Neovim's own z= runs", function()
    local values = make_sut(nil)

    t.eq({ nil, nil }, { values.choices("n", { "z", "=" }), make_sut({ "quick" }).choices("n", { "z", "z" }) })
  end)
end)
