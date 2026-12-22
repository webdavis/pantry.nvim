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

local GROUPED = { groups = true, sort = "alpha" }

local menu_of = function(prefix, keys, counts, order)
  local records = vim.tbl_map(function(key)
    return mapping("n", { prefix, key })
  end, keys)
  local reader, log = make_sut(records, { "<Esc>" }, { usage = summed(counts), order = order or GROUPED })
  reader.follow("n", prefix)
  return vim.tbl_map(function(row)
    return row.key .. " " .. tostring(row.group)
  end, log[1].show or log[1].rows)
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
    local records = {
      mapping("n", { "<Space>", "a" }),
      mapping("n", { "<Space>", "b", "c" }),
      mapping("n", { "<Space>", "d" }),
      mapping("n", { "<Space>", "e" }),
    }
    local counts = { ["n <Space>a"] = 9, ["n <Space>bc"] = 1, ["n <Space>d"] = 2 }
    local reader, log = make_sut(records, { "<Esc>" }, { usage = summed(counts) })

    reader.follow("n", "<Space>")

    t.eq({
      { key = "a", kind = "mapping", group = "most", uses = 9 },
      { key = "b", kind = "group", count = 1, group = "rarely", uses = 1 },
      { key = "d", kind = "mapping", group = "rarely", uses = 2 },
      { key = "e", kind = "mapping", group = "never", uses = 0 },
    }, log[1].show)
  end)

  t.it("shows the rows in the order the options ask for once three keys are used and one is used most", function()
    local shown = menu_of(
      "<Space>",
      { "a", "b", "c", "d" },
      { ["n <Space>d"] = 5, ["n <Space>a"] = 1, ["n <Space>b"] = 1 }
    )

    t.eq({ "d most", "a rarely", "b rarely", "c never" }, shown)
  end)

  t.it("leaves the rows ungrouped in key order while only two keys in the menu are used", function()
    local shown = menu_of("<Space>", { "a", "b", "c", "d" }, { ["n <Space>d"] = 5, ["n <Space>a"] = 1 })

    t.eq({ "a nil", "b nil", "c nil", "d nil" }, shown)
  end)

  t.it("leaves the rows ungrouped however often one key in the menu is used", function()
    local shown = menu_of("<Space>", { "a", "b", "c" }, { ["n <Space>c"] = 40 })

    t.eq({ "a nil", "b nil", "c nil" }, shown)
  end)

  t.it("counts the used keys of each menu apart", function()
    local counts = { ["n <Space>a"] = 5, ["n <Space>b"] = 1, ["n <Space>c"] = 1, ["n gx"] = 6 }

    local space = menu_of("<Space>", { "a", "b", "c" }, counts)
    local g = menu_of("g", { "x", "y", "z" }, counts)

    t.eq({ { "a most", "b rarely", "c rarely" }, { "x nil", "y nil", "z nil" } }, { space, g })
  end)

  t.it("counts a key that leads to longer keys as one used key", function()
    local records = {
      mapping("n", { "<Space>", "a" }),
      mapping("n", { "<Space>", "g", "s" }),
      mapping("n", { "<Space>", "g", "t" }),
      mapping("n", { "<Space>", "z" }),
    }
    local counts = { ["n <Space>a"] = 1, ["n <Space>gs"] = 5, ["n <Space>gt"] = 5 }
    local reader, log = make_sut(records, { "<Esc>" }, { usage = summed(counts), order = GROUPED })

    reader.follow("n", "<Space>")

    t.eq(
      { "a", "g", "z" },
      vim.tbl_map(function(row)
        return row.key .. (row.group and " " .. row.group or "")
      end, log[1].show or log[1].rows)
    )
  end)

  t.it("sorts the rows by use without grouping them while fewer than three keys are used", function()
    local shown = menu_of("<Space>", { "a", "b", "c" }, { ["n <Space>c"] = 9, ["n <Space>b"] = 1 }, {
      groups = true,
      sort = "use",
    })

    t.eq({ "c nil", "b nil", "a nil" }, shown)
  end)

  t.it(
    "keeps the parts of the menu of every key but leaves them unfaded while fewer than three keys are used",
    function()
      local records = { mapping("n", { "a" }), mapping("n", { "b" }, { from_neovim = true }) }
      local reader, log = make_sut(records, { "<Esc>" }, { usage = summed({ ["n a"] = 9 }), order = GROUPED })

      reader.follow("n", nil)

      t.eq(
        { "a yours nil", "b neovim nil" },
        vim.tbl_map(function(row)
          return row.key .. " " .. tostring(row.part) .. " " .. tostring(row.group)
        end, log[1].show or log[1].rows)
      )
    end
  )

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

    t.eq({ { "g", 6 }, { "x", 4 } }, {
      { log[1].show[1].key, log[1].show[1].uses },
      { log[1].show[2].key, log[1].show[2].uses },
    })
  end)

  t.it("leaves the rows ungrouped in key order while no row in the menu is used most", function()
    local records = { mapping("n", { "<Space>", "a" }), mapping("n", { "<Space>", "b" }) }
    local reader, log = make_sut(records, { "<Esc>" }, {
      usage = summed({ ["n <Space>b"] = 4 }),
      order = { groups = true, sort = "alpha" },
    })

    reader.follow("n", "<Space>")

    t.eq({
      { key = "a", kind = "mapping", uses = 0 },
      { key = "b", kind = "mapping", uses = 4 },
    }, log[1].show)
  end)
end)
