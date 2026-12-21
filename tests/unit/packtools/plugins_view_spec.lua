local t = require("test.testutil")

local view = require("pantry.packtools.core.plugins_view")

local titles = function(rows)
  local out = {}
  for _, row in ipairs(rows) do
    if row.section then
      out[#out + 1] = row.section
    end
  end
  return out
end

t.describe("packtools plugins view", function()
  t.it("groups plugins into attention, startup, later and not loaded sections, skipping empty ones", function()
    local rows = view.rows({
      { name = "gone", state = "missing", loaded = false },
      { name = "oil", state = "installed", when = "startup", loaded = true },
      { name = "flash", state = "installed", when = "VeryLazy", loaded = true },
    })

    t.eq({ "needs attention", "loaded at startup", "loaded later" }, titles(rows))
  end)

  t.it("names the plugin on its row so keys can act on it", function()
    local rows = view.rows({ { name = "oil", state = "installed", when = "startup", loaded = true } })

    t.eq("oil", rows[2].name)
  end)

  t.it("fades the section of plugins not loaded this session", function()
    local rows = view.rows({ { name = "dap", state = "installed", when = "<leader>d", loaded = false } })

    t.eq({ "not loaded this session", 0.35 }, { rows[1].section, rows[1].alpha })
  end)

  t.it("counts the plugins in the header", function()
    t.eq("2 plugins", view.header({ {}, {} }))
  end)

  t.it("gives the legend in the plugins view's key order", function()
    t.eq(
      { "u", "K", "r", "x", "gx", "gf", "]v", "q" },
      vim.tbl_map(function(item)
        return item[1]
      end, view.legend)
    )
  end)

  t.it("wraps the legend onto more lines with every key label whole when it does not fit", function()
    t.eq(
      { "u update   K log", "q close" },
      require("pantry.packtools.core.legend").lines({ { "u", "update" }, { "K", "log" }, { "q", "close" } }, 16)
    )
  end)
end)

t.describe("packtools view icons", function()
  t.it("names an icon for each plugin row in its section's colour", function()
    local rows = view.rows({
      { name = "gone", state = "missing" },
      { name = "oil", state = "installed", when = "startup", loaded = true },
    })

    t.eq({ { "err", "err", 1 }, { "ok", "ok", 1 } }, { rows[2].icon, rows[5].icon })
  end)

  t.it("names an icon for each health row", function()
    local rows =
      require("pantry.packtools.core.health_view").rows({ { plugin = "gone", message = "is not installed" } })

    t.eq({ "err", "err", 1 }, rows[2].icon)
  end)
end)

t.describe("packtools view columns", function()
  t.it("keeps two spaces after a long name and shows a revision by its first seven characters", function()
    local name = ("n"):rep(40)
    local row = view.rows({ { name = name, version = ("a"):rep(40), when = "startup", loaded = true } })[2]

    t.eq({ name .. "  ", "aaaaaaa  " }, { row.chunks[1][1], row.chunks[3][1] })
  end)
end)

t.describe("packtools view measures", function()
  local measures = view.measures(
    { { plugin = "oil", ms = 1.25 }, { plugin = "oil", ms = 0.5 }, { plugin = "dap", ms = 3 } },
    { { plugin = "oil", bytes = 1572864 }, { plugin = "total", bytes = 2097152 } }
  )

  t.it("shows a plugin's size on disk and the time it took to load", function()
    local row = view.rows({ { name = "oil", version = "abc", when = "startup", loaded = true } }, measures)[2]

    t.eq("1.5M", vim.trim(row.chunks[2][1]))
    t.eq("1.8 ms  startup", vim.trim(row.chunks[4][1]))
  end)

  t.it("counts the size on disk and the startup time in the header", function()
    local list =
      { { name = "oil", when = "startup", loaded = true }, { name = "dap", when = "ft rust", loaded = true } }

    t.eq("2 plugins  ·  2.0M on disk  ·  startup 1.8 ms", view.header(list, measures))
  end)
end)

t.describe("packtools view at a narrow width", function()
  local text = function(width)
    local measures = view.measures({ { plugin = "oil", ms = 1 } }, { { plugin = "oil", bytes = 1572864 } })
    local row =
      view.rows({ { name = "oil", version = "abc1234", when = "startup", loaded = true } }, measures, width)[2]
    return table.concat(vim.tbl_map(function(chunk)
      return chunk[1]
    end, row.chunks))
  end

  t.it("keeps the name and load time and drops the size, then the revision, when they do not fit", function()
    t.eq({ true, false, false }, {
      text(30):find("1.0 ms  startup", 1, true) ~= nil,
      text(30):find("1.5M", 1, true) ~= nil,
      text(30):find("abc1234", 1, true) ~= nil,
    })
    t.eq({ true, false }, { text(36):find("abc1234", 1, true) ~= nil, text(36):find("1.5M", 1, true) ~= nil })
    t.eq(true, text(120):find("1.5M", 1, true) ~= nil)
  end)
end)
