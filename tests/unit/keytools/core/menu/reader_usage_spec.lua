local t = require("test.testutil")
local Reader = require("tests.helpers.keytools_reader")

local make_sut, mapping = Reader.make_sut, Reader.mapping

local summed = function(counts)
  return function(records)
    local sum = 0
    for _, record in ipairs(records) do
      sum = sum + (counts[record.mode .. " " .. table.concat(record.keys)] or 0)
    end
    return { group = sum >= 5 and "most" or sum > 0 and "rarely" or "never", uses = sum }
  end
end

t.describe("keytools reader usage", function()
  t.it("shows a list that shows at once only after settle ms, and drops it when a key comes first", function()
    local reader, log = make_sut({ mapping("n", { "<Space>", "a" }) }, { "<Esc>" }, { settle = 80 })

    reader.follow("n", "<Space>")

    t.eq({ { show_after = 80, rows = { { key = "a", kind = "mapping" } } }, { cancel = true }, { hide = true } }, log)
  end)

  t.it("notes a use of each mapping it runs, and none of a key it passes on", function()
    local used = {}
    local note = function(record)
      used[#used + 1] = record.mode .. " " .. table.concat(record.keys)
    end
    local first = make_sut(
      { mapping("n", { "g", "c" }), mapping("n", { "g", "c", "c" }) },
      { "c", "j" },
      { used = note }
    )
    local second = make_sut({ mapping("n", { "g", "x" }) }, { "x" }, { used = note })
    local third = make_sut({ mapping("n", { "g", "x" }) }, { "Q" }, { used = note })

    first.follow("n", "g")
    second.follow("n", "g")
    third.follow("n", "g")

    t.eq({ "n gc", "n gx" }, used)
  end)

  t.it("gives each row the group and the uses of the keys that reach it", function()
    local records = { mapping("n", { "<Space>", "a" }), mapping("n", { "<Space>", "b", "c" }) }
    local reader, log = make_sut(records, { "<Esc>" }, { usage = summed({ ["n <Space>a"] = 9 }) })

    reader.follow("n", "<Space>")

    t.eq({
      { key = "a", kind = "mapping", group = "most", uses = 9 },
      { key = "b", kind = "group", count = 1, group = "never", uses = 0 },
    }, log[1].show)
  end)

  t.it("shows the rows in the order the options ask for", function()
    local records = { mapping("n", { "<Space>", "a" }), mapping("n", { "<Space>", "b" }) }
    local reader, log = make_sut(records, { "<Esc>" }, {
      usage = summed({ ["n <Space>b"] = 7 }),
      order = { groups = true, sort = "alpha" },
    })

    reader.follow("n", "<Space>")

    t.eq({ "b", "a" }, {
      log[1].show[1].key,
      log[1].show[2].key,
    })
  end)

  t.it("gives a row that leads to longer keys the uses of every mapping below it", function()
    local records = {
      mapping("n", { "<Space>", "g" }),
      mapping("n", { "<Space>", "g", "s" }),
      mapping("n", { "<Space>", "g", "h", "p" }),
      mapping("n", { "<Space>", "x" }),
    }
    local counts = { ["n <Space>g"] = 1, ["n <Space>gs"] = 2, ["n <Space>ghp"] = 3, ["n <Space>x"] = 4 }
    local reader, log = make_sut(records, { "<Esc>" }, { usage = summed(counts) })

    reader.follow("n", "<Space>")

    t.eq({ { "g", "most", 6 }, { "x", "rarely", 4 } }, {
      { log[1].show[1].key, log[1].show[1].group, log[1].show[1].uses },
      { log[1].show[2].key, log[1].show[2].group, log[1].show[2].uses },
    })
  end)
end)
