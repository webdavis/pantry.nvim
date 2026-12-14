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

  t.it("offers the suggestions for the selected text after z= in visual mode", function()
    local asked
    local values = require("pantry.keytools.core.values").new({
      suggestions = function(mode)
        asked = mode
        return { "quick" }
      end,
    })

    local choices = values.choices("x", { "z", "=" })

    t.eq({ "x", { { key = "1", kind = "mapping", desc = "quick", feed = { "1", "z", "=" } } } }, { asked, choices })
  end)

  t.it("names the menus of registers, marks and spelling, and no other", function()
    local values = make_sut(nil)

    local names = {
      values.name("n", { '"' }),
      values.name("i", { "<C-R>" }),
      values.name("o", { "`" }),
      values.name("x", { "z", "=" }),
      values.name("n", { "g" }),
    }

    t.eq({ "registers", "registers", "marks", "spelling" }, names)
  end)
end)
