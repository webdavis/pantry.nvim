local t = require("test.testutil")

local legend = require("pantry.helptools.core.legend")

local texts = function(rows)
  return vim.tbl_map(function(row)
    return table.concat(vim.tbl_map(function(chunk)
      return chunk[1]
    end, row))
  end, rows)
end

local keys = {
  { "enter", "go to", short = true },
  { "p", "pin" },
  { "x", "unpin" },
  { "q", "close" },
}

t.describe("helptools legend", function()
  t.it("shows the short keys and the key that lists them all", function()
    t.eq({ "enter go to   g? all keys" }, texts(legend(keys, 40, false)))
  end)

  t.it("lists every key when asked, wrapping rows to the width", function()
    t.eq({ "enter go to   p pin   x unpin", "q close   g? fewer keys" }, texts(legend(keys, 30, true)))
  end)
end)
