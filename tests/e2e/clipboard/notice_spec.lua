local t = require("test.testutil")
local n = require("tests.helpers").n
local c = require("tests.helpers.clipboard").copying()

t.describe("clipboard notices", function()
  c.new_child()

  t.it("a warning is cut to the room of the message line, so it never asks for Enter", function()
    c.setup("{ keys = { gs = { text = function() return nil, 'no text is selected' end } } }")
    n.api.nvim_set_option_value("columns", 30, {})

    c.press("gs")

    t.eq(("Nothing to copy: no text is selected"):sub(1, n.api.nvim_get_vvar("echospace")), c.notices()[1].message)
  end)
end)
