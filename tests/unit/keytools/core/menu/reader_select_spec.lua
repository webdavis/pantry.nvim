local t = require("test.testutil")
local Reader = require("tests.helpers.keytools_reader")

local actions, mapping, own = Reader.actions, Reader.mapping, Reader.own

local selecting = function(records, typed, fields)
  local jumped = {}
  local reader, log = Reader.make_sut(
    records,
    typed,
    vim.tbl_extend("force", {
      show = function(rows, _, _, view)
        view.chosen = view.selected and rows[math.min(view.selected, #rows)] or nil
      end,
      jump = function(record)
        jumped[#jumped + 1] = table.concat(record.keys)
      end,
    }, fields or {})
  )
  return reader, log, jumped
end

t.describe("keytools reader selection", function()
  t.it("runs the selected row on Enter as if its key were typed", function()
    local reader, log = selecting({ mapping("n", { "a" }), mapping("n", { "b" }) }, { "<C-N>", "<C-N>", "<CR>" })

    reader.follow("n", nil)

    t.eq({ { hide = true }, { run = "b" } }, actions(log))
  end)

  t.it("runs the selected hit of the filter with its whole sequence", function()
    local reader, log = selecting(
      { mapping("n", { "<Space>", "g", "a" }), mapping("n", { "x" }) },
      { "/", "<C-N>", "<CR>" }
    )

    reader.follow("n", nil)

    t.eq({ { hide = true }, { run = "<Space>ga" } }, actions(log))
  end)

  t.it("opens where the selected key is set with ctrl-] and closes the menu", function()
    local reader, log, jumped = selecting(
      { mapping("n", { "<Space>", "g", "a" }), own("n", { "x" }, { tag = "x" }) },
      { "<C-N>", "<C-N>", "<C-]>" }
    )

    reader.follow("n", nil)

    t.eq({ { "x" }, { hide = true } }, { jumped, actions(log)[1] })
  end)
end)
