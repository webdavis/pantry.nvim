local t = require("test.testutil")
local Reader = require("tests.helpers.keytools_reader")

local make_sut, mapping = Reader.make_sut, Reader.mapping

local trail_of = function(records, typed)
  local trail = {}
  local reader, log = make_sut(records, typed, {
    show = function(rows, keys, name)
      trail[#trail + 1] = {
        table.concat(keys),
        name,
        table.concat(vim.tbl_map(function(row)
          return row.key
        end, rows)),
      }
    end,
  })
  return reader, trail, log
end

t.describe("keytools reader for every key", function()
  t.it("shows every first key at once, goes down into a group and back up with backspace", function()
    local reader, trail, log = trail_of(
      { mapping("n", { "<Space>", "a" }), mapping("n", { "x" }) },
      { "<Space>", "<BS>", "<BS>" }
    )

    reader.follow("n", nil)

    t.eq({
      { "", "all keys", "<Space>x" },
      { "<Space>", "leader", "a" },
      { "", "all keys", "<Space>x" },
    }, trail)
    t.eq({ hide = true }, log[#log])
  end)
end)
