local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.core.popup.layout").new({
    cells = vim.fn.strdisplaywidth,
    label = function(key)
      return key
    end,
  })
end

local title = function(text)
  return { { " " }, { "── ", "KeytoolsRule" }, { text, "KeytoolsTitle" }, { " ──", "KeytoolsRule" } }
end

t.describe("keytools popup layout parts", function()
  t.it("shows this file's keys, then the user's, then Neovim's own, each under its title", function()
    local layout = make_sut()

    local shown = layout.of({
      { key = "x", desc = "Cut", kind = "mapping", group = "most", part = "neovim" },
      { key = "a", desc = "Add", kind = "mapping", group = "never", part = "yours" },
      { key = "K", desc = "Hover", kind = "mapping", group = "most", part = "file" },
    }, {})

    t.eq({
      title("this file"),
      { { " " }, { "K", "KeytoolsKey" }, { "  Hover", "KeytoolsText" } },
      {},
      title("yours"),
      { { " " }, { "a", "KeytoolsKey" }, { "  Add", "KeytoolsText" } },
      {},
      title("neovim"),
      { { " " }, { "x", "KeytoolsKey" }, { "  Cut", "KeytoolsText" } },
    }, { unpack(shown.rows, 3, 10) })
  end)
end)
