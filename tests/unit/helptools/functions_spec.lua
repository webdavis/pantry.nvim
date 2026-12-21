local t = require("test.testutil")

local functions = require("pantry.helptools.core.functions")

t.describe("helptools functions", function()
  t.it("reads a public function with the note written above it", function()
    local text = "local M = {}\n\n---Open a folder in oil.\nfunction M.open(dir) end\n\nreturn M\n"

    t.eq({ { name = "open", note = "Open a folder in oil." } }, functions(text))
  end)

  t.it("reads a function assigned to a field of the module", function()
    local text = "local M = {}\n---Close the window.\nM.close = function() end\nreturn M\n"

    t.eq({ { name = "close", note = "Close the window." } }, functions(text))
  end)

  t.it("takes the first plain line of the comment as the note, and none without a comment", function()
    local text = table.concat({
      "local M = {}",
      "---Toggle hidden files.",
      "---Shows dotfiles too.",
      "---@param on boolean",
      "function M.toggle(on) end",
      "local x = 1",
      "function M.plain() end",
      "return M",
    }, "\n")

    t.eq({ { name = "toggle", note = "Toggle hidden files." }, { name = "plain" } }, functions(text))
  end)

  t.it("leaves out private functions and functions of other tables", function()
    local text =
      "local M = {}\nlocal H = {}\nfunction M._cache() end\nfunction H.open() end\nfunction M.open() end\nreturn M\n"

    t.eq({ { name = "open" } }, functions(text))
  end)

  t.it("lists the functions a loaded module has, with notes from its source where written", function()
    local text = "local M = {}\n---Open a folder.\nfunction M.open() end\nreturn M\n"

    local rows = functions(text, { "toggle", "open", "_cache" })

    t.eq({ { name = "open", note = "Open a folder." }, { name = "toggle" } }, rows)
  end)
end)
