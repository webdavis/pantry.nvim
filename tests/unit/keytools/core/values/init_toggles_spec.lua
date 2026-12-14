local t = require("test.testutil")

local make_sut = function(toggles)
  return require("pantry.keytools.core.values").new({
    toggles = toggles,
    typed = function(written)
      return (written:gsub("<leader>", "<Space>"))
    end,
  })
end

t.describe("keytools toggle values", function()
  t.it("shows each toggle's state now as on or off, and leaves the other rows alone", function()
    local values = make_sut({
      ["<leader>uw"] = function()
        return true
      end,
      ["<leader>us"] = function()
        return false
      end,
    })

    local rows = values.rows("n", { "<Space>", "u" }, { { key = "s" }, { key = "w" }, { key = "x" } })

    t.eq({ { key = "s", value = "off" }, { key = "w", value = "on" }, { key = "x" } }, rows)
  end)

  t.it("shows a toggle added after the values were made", function()
    local toggles = {}
    local values = make_sut(toggles)

    toggles["<leader>uw"] = function()
      return true
    end

    t.eq({ { key = "w", value = "on" } }, values.rows("n", { "<Space>", "u" }, { { key = "w" } }))
  end)
end)
