local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.core.menu.order")
end

local keys = function(rows)
  return table.concat(vim.tbl_map(function(row)
    return row.key
  end, rows))
end

local rows = {
  { key = "a", group = "never", uses = 0 },
  { key = "b", group = "most", uses = 5 },
  { key = "c", group = "rarely", uses = 2 },
  { key = "d", group = "most", uses = 9 },
  { key = "e", group = "rarely", uses = 1 },
}

t.describe("keytools order", function()
  t.it("orders rows by group, most used first, then by key", function()
    local order = make_sut()

    local ordered = order.rows(rows, { groups = true, sort = "alpha" })

    t.eq("bdcea", keys(ordered))
  end)

  t.it("orders rows by uses, most first, inside each group and overall, then by key", function()
    local order = make_sut()
    local tied = vim.list_extend({ { key = "f", group = "most", uses = 5 } }, rows)

    local grouped = order.rows(tied, { groups = true, sort = "use" })
    local overall = order.rows(tied, { groups = false, sort = "use" })

    t.eq({ "dbfcea", "dbfcea" }, { keys(grouped), keys(overall) })
  end)
end)
