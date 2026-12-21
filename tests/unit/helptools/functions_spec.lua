local t = require("test.testutil")

local functions = require("pantry.helptools.core.functions")

t.describe("helptools functions", function()
  t.it("reads a public function with the note written above it", function()
    local text = "local M = {}\n\n---Open a folder in oil.\nfunction M.open(dir) end\n\nreturn M\n"

    t.eq({ { name = "open", args = "dir", note = "Open a folder in oil." } }, functions(text))
  end)

  t.it("reads a function assigned to a field of the module", function()
    local text = "local M = {}\n---Close the window.\nM.close = function() end\nreturn M\n"

    t.eq({ { name = "close", args = "", note = "Close the window." } }, functions(text))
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

    t.eq(
      { { name = "toggle", args = "on", note = "Toggle hidden files." }, { name = "plain", args = "" } },
      functions(text)
    )
  end)

  t.it("leaves out private functions and functions of other tables", function()
    local text =
      "local M = {}\nlocal H = {}\nfunction M._cache() end\nfunction H.open() end\nfunction M.open() end\nreturn M\n"

    t.eq({ { name = "open", args = "" } }, functions(text))
  end)

  t.it("lists the functions a loaded module has, with notes from its source where written", function()
    local text = "local M = {}\n---Open a folder.\nfunction M.open() end\nreturn M\n"

    local rows = functions(text, { "toggle", "open", "_cache" })

    t.eq({ { name = "open", args = "", note = "Open a folder." }, { name = "toggle" } }, rows)
  end)

  t.it("reads the parameters a function takes as written in its source", function()
    local text = "local M = {}\nfunction M.setup( opts ,  extra )\nend\nM.jump = function(...) end\nreturn M\n"

    t.eq({ { name = "setup", args = "opts, extra" }, { name = "jump", args = "..." } }, functions(text))
  end)

  t.it("keeps a function whose parameters run over several lines, without claiming them", function()
    local text = "local M = {}\n---Set it up.\nfunction M.setup(opts,\n  extra)\nend\nreturn M\n"

    t.eq({ { name = "setup", note = "Set it up." } }, functions(text))
  end)
end)
