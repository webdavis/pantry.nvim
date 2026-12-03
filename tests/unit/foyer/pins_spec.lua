local t = require("test.testutil")
local eq = t.eq

t.describe("foyer pins", function()
  local every_file_exists = function()
    return true
  end

  t.it("a pin is listed with its letter and its place in the project", function()
    local pins = require("pantry.foyer.pins").present({ r = "README.md" }, "/project", every_file_exists)
    eq({ { key = "r", name = "README.md", path = "/project/README.md" } }, pins)
  end)

  t.it("a pin whose file is missing is left out", function()
    local exists = function(path)
      return path == "/project/README.md"
    end
    local pins = require("pantry.foyer.pins").present({ r = "README.md", a = "AGENTS.md" }, "/project", exists)
    eq({ { key = "r", name = "README.md", path = "/project/README.md" } }, pins)
  end)

  local letters = function(pins)
    return vim.tbl_map(function(pin)
      return pin.key
    end, pins)
  end

  t.it("pins are listed in letter order", function()
    local pins = { t = "TASKS.md", j = "justfile", r = "README.md", a = "AGENTS.md", z = "z", b = "b", m = "m" }
    eq(
      { "a", "b", "j", "m", "r", "t", "z" },
      letters(require("pantry.foyer.pins").present(pins, "/project", every_file_exists))
    )
  end)

  t.it("a pin on q or on a row key is left out", function()
    local pins = { q = "quit.md", ["1"] = "one.md", ["<CR>"] = "enter.md", r = "README.md" }
    eq({ "r" }, letters(require("pantry.foyer.pins").present(pins, "/project", every_file_exists)))
  end)

  t.it("a pin set to false is left out", function()
    local pins = { r = "README.md", t = false }
    eq({ "r" }, letters(require("pantry.foyer.pins").present(pins, "/project", every_file_exists)))
  end)

  t.it("pins = false lists no pins", function()
    eq({}, require("pantry.foyer.pins").present(false, "/project", every_file_exists))
  end)
end)
