local t = require("test.testutil")
local eq = t.eq

t.describe("foyer keyrow", function()
  local texts = function(lines)
    return vim.tbl_map(function(line)
      return table.concat(vim.tbl_map(function(segment)
        return segment[1]
      end, line))
    end, lines)
  end

  local pins = {
    { key = "r", name = "README.md" },
    { key = "t", name = "TASKS.md" },
    { key = "j", name = "justfile" },
  }

  t.it("the pins are letter keycaps under a label naming the project path, wrapped to the width", function()
    local lines = require("pantry.foyer.keyrow").pins(pins, "~/w/pantry", 40)
    eq({
      "  Project files in ~/w/pantry",
      "   r  README.md    t  TASKS.md",
      "   j  justfile",
    }, texts(lines))
    eq("PantryFoyerLabel", lines[1][2][2])
    eq({ " r ", "PantryFoyerKey", mark = "key" }, lines[2][2])
  end)

  t.it("the actions are letter keycaps with their descriptions", function()
    local actions = { { key = "f", desc = "find" }, { key = "g", desc = "grep" } }
    eq({ "   f  find    g  grep" }, texts(require("pantry.foyer.keyrow").actions(actions, 40)))
    eq({}, require("pantry.foyer.keyrow").actions({}, 40))
  end)
end)
