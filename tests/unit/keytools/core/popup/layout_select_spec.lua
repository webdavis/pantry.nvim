local t = require("test.testutil")

local make_sut = function(room)
  return require("pantry.keytools.core.popup.layout").new({
    cells = vim.fn.strdisplaywidth,
    label = function(key)
      return key
    end,
    room = room,
  })
end

local ROWS = {
  { key = "a", desc = "Add", kind = "mapping", group = "most", part = "yours" },
  { key = "x", desc = "Cut", kind = "mapping", group = "most", part = "neovim" },
}

t.describe("keytools popup layout selection", function()
  t.it("marks the selected row in the order the rows show, past the parts' titles", function()
    local layout = make_sut()

    local shown = layout.of(ROWS, {}, "all keys", { page = 0, selected = 2 })

    t.eq({ 2, "x", 7 }, { shown.selected, shown.chosen.key, shown.line })
    t.eq({ " " }, shown.rows[shown.line][1])
    t.eq("x", shown.rows[shown.line][2][1])
  end)

  t.it("keeps the selection on the last row when it moves past it", function()
    local layout = make_sut()

    local shown = layout.of(ROWS, {}, "all keys", { page = 0, selected = 9 })

    t.eq({ 2, "x" }, { shown.selected, shown.chosen.key })
  end)

  t.it("scrolls a tall menu so the selected row shows", function()
    local rows = {}
    for number = 1, 30 do
      rows[number] = { key = ("%02d"):format(number), desc = "row", kind = "mapping" }
    end
    local layout = make_sut(function()
      return 14
    end)

    local shown = layout.of(rows, { "g" }, nil, { page = 0, selected = 25 })

    t.eq("25", shown.rows[shown.line][2][1])
  end)

  t.it("names the keys that select, run and go to a row in a second legend row of the menu of every key", function()
    local layout = make_sut()

    local shown = layout.of(ROWS, {}, "all keys", { page = 0, everything = true })

    local last = vim.tbl_map(function(chunk)
      return chunk[1]
    end, shown.rows[#shown.rows])
    t.eq("<C-n>/<C-p> select   <CR> run   <C-]> go to", vim.trim(table.concat(last)))
  end)
end)
