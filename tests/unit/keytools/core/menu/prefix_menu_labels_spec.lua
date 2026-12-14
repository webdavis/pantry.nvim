local t = require("test.testutil")

local rows_after = function(records, labels, mode, first)
  local shown
  local menu = require("pantry.keytools.core.menu.prefix_menu").new({
    records = function(asked)
      return vim.tbl_filter(function(record)
        return record.mode == asked
      end, records)
    end,
    typed = function(written)
      return (written:gsub("<leader>", "<Space>"))
    end,
    buffer = function()
      return 1
    end,
    layout = {
      of = function(rows)
        shown = vim.tbl_map(function(row)
          return row.key .. " " .. tostring(row.desc)
        end, rows)
        return { page = 0 }
      end,
    },
    values = {
      prefixes = {},
      rows = function(_, _, rows)
        return rows
      end,
      name = function() end,
      choices = function() end,
    },
    read_key_after = function(_, work)
      work()
      return "<Esc>"
    end,
    waiting = function()
      return false
    end,
    show = function() end,
    hide = function() end,
    replaying = function()
      return false
    end,
    leader = function()
      return " "
    end,
    usage = function()
      return {}
    end,
  }, { labels = labels, groups = {}, icons = {}, exclude = {}, pause = 0, settle = 0, order = {} })

  menu.follow(mode, first)
  return shown
end

local mapping = function(mode, keys, desc)
  return { mode = mode, keys = keys, id = table.concat(keys), desc = desc }
end

t.describe("keytools prefix menu labels", function()
  t.it("shows a labelled key in its mode's menu at its place, with the label as its description", function()
    local shown = rows_after({ mapping("o", { "i" }) }, { o = { ib = "balanced ( [ {" } }, "o", "i")

    t.eq({ "b balanced ( [ {" }, shown)
  end)

  t.it("keeps a mapping's own description over a label, and gives a mapping without one the label's", function()
    local labels = { o = { ib = "balanced ( [ {", iq = "quote" } }
    local records = { mapping("o", { "i" }), mapping("o", { "i", "b" }, "block"), mapping("o", { "i", "q" }) }

    t.eq({ "b block", "q quote" }, rows_after(records, labels, "o", "i"))
  end)

  t.it("gives every mode named together the same labels", function()
    local labels = { xo = { iq = "quote" } }
    local records = { mapping("x", { "i" }), mapping("o", { "i" }) }

    local visual, pending = rows_after(records, labels, "x", "i"), rows_after(records, labels, "o", "i")

    t.eq({ { "q quote" }, { "q quote" } }, { visual, pending })
  end)
end)
