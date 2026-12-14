local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.fold")
end

local mapping = function(key, desc, group)
  return { key = key, desc = desc, kind = "mapping", group = group or "most" }
end

t.describe("keytools folded rows", function()
  t.it("folds rows whose descriptions differ only by the key itself into one row naming the keys", function()
    local fold = make_sut()

    local rows = fold.rows({
      mapping(",", "toggle , at end of line"),
      mapping(".", "toggle . at end of line"),
      mapping(":", "toggle : at end of line"),
      mapping(";", "toggle ; at end of line"),
      mapping("a", "Add"),
    })

    t.eq({
      { key = ",", desc = "toggle , . : ; at end of line", kind = "mapping", group = "most", folded = true },
      mapping("a", "Add"),
    }, rows)
  end)
end)
