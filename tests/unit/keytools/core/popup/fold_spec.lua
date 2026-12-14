local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.core.popup.fold")
end

local mapping = function(key, desc, group)
  return { key = key, desc = desc, kind = "mapping", group = group or "most" }
end

t.describe("keytools folded rows", function()
  t.it("folds rows whose descriptions differ only by the key itself into one row of the keys", function()
    local fold = make_sut()

    local rows = fold.rows({
      mapping(",", "toggle , at end of line"),
      mapping(".", "toggle . at end of line"),
      mapping(":", "toggle : at end of line"),
      mapping(";", "toggle ; at end of line"),
      mapping("a", "Add"),
    })

    t.eq({
      {
        key = ",",
        desc = "toggle at end of line",
        kind = "mapping",
        group = "most",
        folded = { ",", ".", ":", ";" },
      },
      mapping("a", "Add"),
    }, rows)
  end)

  t.it("names a run of numbers as a range", function()
    local fold = make_sut()

    local rows = fold.rows({
      mapping("1", "Harpoon: jump to file 1"),
      mapping("2", "Harpoon: jump to file 2"),
      mapping("3", "Harpoon: jump to file 3"),
    })

    t.eq({ { "1", "3", range = true }, "Harpoon: jump to file" }, { rows[1].folded, rows[1].desc })
  end)

  t.it("folds keys that differ only by a number when the description names that number", function()
    local fold = make_sut()

    local rows = fold.rows({
      mapping("<M-1>", "go to tab 1"),
      mapping("<M-2>", "go to tab 2"),
      mapping("<M-3>", "go to tab 3"),
    })

    t.eq({
      {
        key = "<M-1>",
        desc = "go to tab",
        kind = "mapping",
        group = "most",
        folded = { "<M-1>", "<M-3>", range = true },
      },
    }, rows)
  end)

  t.it("never folds rows that differ in another way, or whose description names the key twice or not at all", function()
    local fold = make_sut()
    local rows = {
      mapping("1", "jump to file 1", "most"),
      mapping("2", "jump to file 2", "rarely"),
      { key = "3", desc = "go 3", kind = "mapping", group = "most", owner = "A" },
      { key = "4", desc = "go 4", kind = "mapping", group = "most", owner = "B" },
      { key = "5", desc = "menu 5", kind = "both", group = "most" },
      { key = "6", desc = "menu 6", kind = "both", group = "most" },
      mapping("x", "swap x with x"),
      mapping("y", "swap y with y"),
      mapping("a", "Add"),
      mapping("b", "Add"),
    }

    t.eq(rows, fold.rows(rows))
  end)
end)
