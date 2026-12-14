local t = require("test.testutil")
local core_keys = require("pantry.keytools.core.keys")

local mapping = function(mode, keys, fields)
  return vim.tbl_extend("force", { mode = mode, keys = keys, id = table.concat(keys) }, fields or {})
end

local own = function(mode, keys, fields)
  return vim.tbl_extend("force", { mode = mode, keys = keys }, fields or {})
end

local make_sut = function(records, typed, fields)
  local log = {}
  local keys = core_keys.table(records)
  local ports = vim.tbl_extend("force", {
    key_table = function(mode)
      return {
        follow = function(prefix)
          return keys.follow(mode, prefix)
        end,
      }
    end,
    read_key = function()
      return assert(table.remove(typed, 1), "read a key nobody typed")
    end,
    show = function(rows)
      log[#log + 1] = { show = rows }
    end,
    show_after = function(ms, rows)
      log[#log + 1] = { show_after = ms, rows = rows }
      return function()
        log[#log + 1] = { cancel = true }
      end
    end,
    hide = function()
      log[#log + 1] = { hide = true }
    end,
    run = function(record, count, register, before, after)
      log[#log + 1] =
        { run = table.concat(record.keys), count = count, register = register, before = before, after = after }
    end,
    pass = function(passed, count, register)
      log[#log + 1] = { pass = table.concat(passed), count = count, register = register }
    end,
    used = function() end,
    usage = function()
      return {}
    end,
    replaying = function()
      return false
    end,
    waiting = function()
      return false
    end,
    leader = function()
      return "<Space>"
    end,
    pause = 300,
    settle = 0,
    order = { groups = false, sort = "alpha" },
  }, fields or {})
  return require("pantry.keytools.core.menu.reader").new(ports), log
end

local actions = function(log)
  return vim.tbl_filter(function(entry)
    return entry.show == nil and entry.show_after == nil and entry.cancel == nil
  end, log)
end

t.describe("keytools reader", function()
  t.it("shows what can follow the leader at once, and hides on <Esc> without running anything", function()
    local reader, log = make_sut(
      { mapping("n", { "<Space>", "a" }, { desc = "Add", owner = "config" }), mapping("x", { "<Space>", "b" }) },
      { "<Esc>" }
    )

    reader.follow("n", "<Space>")

    t.eq({ { show = { { key = "a", desc = "Add", kind = "mapping", owner = "config" } } }, { hide = true } }, log)
  end)

  t.it("lists what follows g only after the pause, and drops that list when a key comes first", function()
    local reader, log = make_sut({ mapping("n", { "g", "x" }) }, { "<Esc>" })

    reader.follow("n", "g")

    t.eq({
      { show_after = 300, rows = { { key = "x", kind = "mapping" } } },
      { cancel = true },
      { hide = true },
    }, log)
  end)

  t.it("hides and runs a mapping that a key completes, with the count and register", function()
    local reader, log = make_sut({ mapping("n", { "g", "x" }) }, { "x" })

    reader.follow("n", "g", 3, "a")

    t.eq({ { hide = true }, { run = "gx", count = 3, register = "a" } }, actions(log))
  end)

  t.it("follows a key that starts longer mappings, listing it as a group with the number of keys under it", function()
    local reader, log = make_sut({
      mapping("n", { "<Space>", "g", "b" }),
      mapping("n", { "<Space>", "g", "s" }),
      mapping("n", { "<Space>", "a" }),
    }, { "g", "b" })

    reader.follow("n", "<Space>")

    t.eq({
      { show = { { key = "a", kind = "mapping" }, { key = "g", kind = "group", count = 2 } } },
      { show = { { key = "b", kind = "mapping" }, { key = "s", kind = "mapping" } } },
      { hide = true },
      { run = "<Space>gb" },
    }, log)
  end)

  t.it("runs a mapping that also starts longer mappings when <CR> follows it", function()
    local reader, log = make_sut(
      { mapping("n", { "<Space>", "p" }), mapping("n", { "<Space>", "p", "p" }) },
      { "p", "<CR>" }
    )

    reader.follow("n", "<Space>", 2, "a")

    t.eq({ { hide = true }, { run = "<Space>p", count = 2, register = "a" } }, actions(log))
  end)

  t.it("hides and passes every key typed so far on to Neovim when nothing follows the last one", function()
    local reader, log = make_sut({ mapping("n", { "<Space>", "g", "b" }) }, { "g", "Q" })

    reader.follow("n", "<Space>", 3, "a")

    t.eq({ { hide = true }, { pass = "<Space>gQ", count = 3, register = "a" } }, actions(log))
  end)

  t.it("runs the longest mapping typed so far and passes the keys after it on when nothing follows", function()
    local reader, log = make_sut({ mapping("n", { "g", "c" }), mapping("n", { "g", "c", "c" }) }, { "c", "j" })

    reader.follow("n", "g", 3, "a")

    t.eq({ { hide = true }, { run = "gc", count = 3, register = "a", after = { "j" } } }, actions(log))
  end)

  t.it("goes up one key on <BS>", function()
    local reader, log = make_sut(
      { mapping("n", { "<Space>", "g", "b" }), mapping("n", { "<Space>", "a" }) },
      { "g", "<BS>", "a" }
    )

    reader.follow("n", "<Space>")

    t.eq({ { hide = true }, { run = "<Space>a" } }, actions(log))
  end)

  t.it("cancels on <BS> at the first key", function()
    local reader, log = make_sut({ mapping("n", { "<Space>", "a" }) }, { "<BS>" })

    reader.follow("n", "<Space>")

    t.eq({ { hide = true } }, actions(log))
  end)

  t.it("passes one of Neovim's own keys on to Neovim when a key completes it", function()
    local reader, log = make_sut(
      { own("n", { "g", "g" }, { desc = "first line" }), mapping("n", { "g", "x" }) },
      { "g" }
    )

    reader.follow("n", "g", 3, "a")

    t.eq({ { hide = true }, { pass = "gg", count = 3, register = "a" } }, actions(log))
  end)

  t.it(
    "passes the keys on when a character follows one of Neovim's own keys that longer mappings start with",
    function()
      local reader, log = make_sut(
        { own("n", { "g", "r" }, { arg = "char" }), mapping("n", { "g", "r", "n" }) },
        { "r", "x" }
      )

      reader.follow("n", "g")

      t.eq({ { hide = true }, { pass = "grx" } }, actions(log))
    end
  )

  t.it("follows an operator with the keys of operator-pending mode, and lists them at once after two keys", function()
    local word, paragraph = own("o", { "i", "w" }), own("o", { "i", "p" })
    local reader, log = make_sut({
      own("n", { "y" }, { arg = "motion" }),
      own("n", { "y", "y" }),
      word,
      paragraph,
    }, { "i", "w" })

    reader.follow("n", "y", 2, "a")

    t.eq({
      { show_after = 300, rows = { { key = "i", kind = "group", count = 2 }, { key = "y", kind = "mapping" } } },
      { cancel = true },
      {
        show = {
          { key = "p", kind = "mapping", object = paragraph },
          { key = "w", kind = "mapping", object = word },
        },
      },
      { hide = true },
      { pass = "yiw", count = 2, register = "a" },
    }, log)
  end)

  t.it("gives each row after an operator and i or a the operator-pending object it names", function()
    local word, block = own("o", { "a", "w" }), mapping("o", { "a", "b" })
    local reader, log = make_sut({
      own("n", { "c" }, { arg = "motion" }),
      mapping("n", { "c", "a", "x" }),
      word,
      block,
    }, { "a", "<Esc>" })

    reader.follow("n", "c")

    t.eq({
      { key = "b", kind = "mapping", object = block },
      { key = "w", kind = "mapping", object = word },
      { key = "x", kind = "mapping" },
    }, log[3].show)
  end)

  t.it("runs an operator-pending mapping after the operator typed before it", function()
    local reader, log = make_sut({
      own("n", { "d" }, { arg = "motion" }),
      own("n", { "d", "d" }),
      mapping("o", { "i", "n" }),
      own("o", { "i", "w" }),
    }, { "i", "n" })

    reader.follow("n", "d", 2, "a")

    t.eq({ { hide = true }, { run = "in", count = 2, register = "a", before = { "d" } } }, actions(log))
  end)

  t.it("shows nothing while a macro is replaying, and resolves the keys the same way", function()
    local reader, log = make_sut({ mapping("n", { "<Space>", "g", "b" }) }, { "g", "b" }, {
      replaying = function()
        return true
      end,
    })

    reader.follow("n", "<Space>")

    t.eq({ { hide = true }, { run = "<Space>gb" } }, log)
  end)

  t.it("passes no count or register outside normal mode, where Neovim has already used them", function()
    local reader, log = make_sut({ own("x", { "i", "w" }) }, { "w" })

    reader.follow("x", "i", 2, "a")

    t.eq({ { hide = true }, { pass = "iw" } }, actions(log))
  end)

  t.it("shows nothing at once when the next key is already waiting, and reads on", function()
    local reader, log = make_sut({ mapping("n", { "<Space>", "a" }) }, { "a" }, {
      waiting = function()
        return true
      end,
    })

    reader.follow("n", "<Space>")

    t.eq({ { hide = true }, { run = "<Space>a" } }, log)
  end)

  t.it("goes back to the keys after an operator on <BS>, and cancels on a second one", function()
    local word = own("o", { "i", "w" })
    local reader, log = make_sut({
      own("n", { "d" }, { arg = "motion" }),
      own("n", { "d", "d" }),
      word,
    }, { "i", "<BS>", "<BS>" })

    reader.follow("n", "d")

    local after_operator = { { key = "d", kind = "mapping" }, { key = "i", kind = "group", count = 1 } }
    t.eq({
      { show_after = 300, rows = after_operator },
      { cancel = true },
      { show = { { key = "w", kind = "mapping", object = word } } },
      { show_after = 300, rows = after_operator },
      { cancel = true },
      { hide = true },
    }, log)
  end)

  t.it("forgets an operator that <BS> takes back", function()
    local reader, log = make_sut({
      own("n", { "g", "u" }, { arg = "motion" }),
      own("n", { "g", "u", "u" }),
      own("n", { "g", "g" }),
      own("o", { "i", "w" }),
    }, { "u", "<BS>", "<Esc>" })

    reader.follow("n", "g")

    local after_g = { { key = "g", kind = "mapping" }, { key = "u", kind = "both", count = 1 } }
    t.eq({ show_after = 300, rows = after_g }, log[4])
  end)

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

  local summed = function(counts)
    return function(records)
      local sum = 0
      for _, record in ipairs(records) do
        sum = sum + (counts[record.mode .. " " .. table.concat(record.keys)] or 0)
      end
      return { group = sum >= 5 and "most" or sum > 0 and "rarely" or "never", uses = sum }
    end
  end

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

  t.it("tells the menu the keys pressed so far and the name of the group they open", function()
    local trail = {}
    local reader = make_sut(
      { mapping("n", { "<Space>", "h" }, { desc = "Harpoon" }), mapping("n", { "<Space>", "h", "a" }) },
      { "h", "<BS>", "<Esc>" },
      {
        show = function(_, keys, name)
          trail[#trail + 1] = { table.concat(keys, " "), name }
        end,
      }
    )

    reader.follow("n", "<Space>")

    t.eq({ { "<Space>", "leader" }, { "<Space> h", "Harpoon" }, { "<Space>", "leader" } }, trail)
  end)

  t.it("names a group as the groups option names its prefix, in the header and in its row above", function()
    local shown = {}
    local reader = make_sut({ mapping("n", { "<Space>", "g", "b" }) }, { "g", "<Esc>" }, {
      groups = { ["<Space>g"] = "git" },
      show = function(rows, _, name)
        shown[#shown + 1] = { rows[1].desc, name }
      end,
    })

    reader.follow("n", "<Space>")

    t.eq({ { "git", "leader" }, { nil, "git" } }, shown)
  end)

  t.it("gives a row the icon of its keys, or else of the nearest prefix the icons option names", function()
    local icons = {}
    local reader = make_sut(
      { mapping("n", { "<Space>", "g", "b" }), mapping("n", { "<Space>", "g", "c" }), mapping("n", { "<Space>", "a" }) },
      { "g", "<Esc>" },
      {
        icons = { ["<Space>g"] = { "G", "KeytoolsIconGit" }, ["<Space>gc"] = { "C" } },
        show = function(rows)
          icons[#icons + 1] = vim.tbl_map(function(row)
            return { row.key, row.icon }
          end, rows)
        end,
      }
    )

    reader.follow("n", "<Space>")

    t.eq({
      { { "a" }, { "g", { "G", "KeytoolsIconGit" } } },
      { { "b", { "G", "KeytoolsIconGit" } }, { "c", { "C" } } },
    }, icons)
  end)

  t.it("scrolls the rows a page down with <C-D> and up with <C-U>, and passes neither on", function()
    local pages = {}
    local reader, log = make_sut({ mapping("n", { "<Space>", "a" }) }, { "<C-D>", "<C-D>", "<C-U>", "<Esc>" }, {
      show = function(_, _, _, view)
        pages[#pages + 1] = view.page
      end,
    })

    reader.follow("n", "<Space>")

    t.eq({ { 0, 1, 2, 1 }, { { hide = true } } }, { pages, log })
  end)

  t.it(
    "filters with what is typed after /, and leaves the filter on escape or on backspace once it is empty",
    function()
      local filters = {}
      local typed = { "/", "a", "d", "<BS>", "<BS>", "<BS>", "/", "x", "<Esc>", "<Esc>" }
      local reader, log = make_sut({ mapping("n", { "<Space>", "a" }, { desc = "Add" }) }, typed, {
        show = function(_, _, _, view)
          filters[#filters + 1] = view.filter or false
        end,
      })

      reader.follow("n", "<Space>")

      t.eq({ { false, "", "a", "ad", "a", "", false, "", "x", false }, { { hide = true } } }, { filters, log })
    end
  )
end)
