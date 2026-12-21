local t = require("test.testutil")

local view = require("pantry.packtools.core.update_view")

local titles = function(rows)
  local out = {}
  for _, row in ipairs(rows) do
    if row.section then
      out[#out + 1] = row.section
    end
  end
  return out
end

local pending = {
  { plugin = "blink", commits = 3, breaking = true, breaking_commits = { { rev = "c1", subject = "feat!: drop v1" } } },
  { plugin = "oil", commits = 1 },
  { plugin = "xcode", commits = 2 },
  { plugin = "flash", commits = 4 },
}
local list = { { name = "xcode", hold = "until Xcode 27" }, { name = "oil" } }

t.describe("packtools update view", function()
  t.it("says it is fetching while the pending updates are not known yet", function()
    t.eq({ { section = "fetching", alpha = 0.35 } }, view.rows(nil, list, {}))
    t.eq("fetching the new commits…", view.header(nil, list, {}))
  end)

  t.it("puts breaking updates first, then updates, then held and skipped plugins", function()
    local rows = view.rows(pending, list, { flash = true })

    t.eq({ "breaking", "updates", "held", "skipped" }, titles(rows))
  end)

  t.it("marks a held plugin's row so it is never updated", function()
    local rows = view.rows(pending, list, {})
    local held = vim.tbl_filter(function(row)
      return row.name == "xcode"
    end, rows)

    t.eq("until Xcode 27", held[1].held)
  end)

  t.it("applies every update except the held and the skipped ones", function()
    t.eq({ "blink", "oil" }, view.apply_all(pending, list, { flash = true }))
  end)

  t.it("counts the updates, the breaking ones, the held and the skipped in the header", function()
    t.eq("2 updates, 1 breaking  ·  1 held  ·  1 skipped", view.header(pending, list, { flash = true }))
  end)
end)

t.describe("packtools update view commits", function()
  local log = {
    { rev = "aaaaaaa111", subject = "feat!: drop v1" },
    { rev = "bbbbbbb222", subject = "fix: b" },
    { rev = "ccccccc333", subject = "fix: c" },
    { rev = "ddddddd444", subject = "fix: d" },
  }

  t.it(
    "lists a plugin's newest commits under it, says how many more there are, and names the plugin on each",
    function()
      local rows = view.rows({ { plugin = "blink", commits = 4, log = log } }, {}, {})

      t.eq(
        {
          { "blink", "> aaaaaaa │ feat!: drop v1" },
          { "blink", "> bbbbbbb │ fix: b" },
          { "blink", "> ccccccc │ fix: c" },
          { "blink", "… 1 more" },
        },
        vim.tbl_map(function(row)
          return {
            row.name,
            vim.trim(table.concat(vim.tbl_map(function(c)
              return c[1]
            end, row.chunks))),
          }
        end, vim.list_slice(rows, 3))
      )
    end
  )

  t.it("keeps a held plugin's hold on its commit lines", function()
    local rows = view.rows(
      { { plugin = "xcode", commits = 1, log = { log[2] } } },
      { { name = "xcode", hold = "for now" } },
      {}
    )

    t.eq("for now", rows[3].held)
  end)
end)

t.describe("packtools update view up to date", function()
  t.it("lists last, faded, the installed plugins with nothing new", function()
    local rows = view.rows({ { plugin = "oil", commits = 1 } }, { { name = "oil" }, { name = "flash" } }, {})

    t.eq({ "up to date", 0.35, "flash" }, { rows[#rows - 1].section, rows[#rows - 1].alpha, rows[#rows].name })
  end)
end)

t.describe("packtools update view progress", function()
  t.it("says how many plugins it has fetched so far", function()
    t.eq("fetching 3 of 10 plugins…", view.header(nil, {}, {}, { done = 3, total = 10 }))
  end)
end)

t.describe("packtools update view failures", function()
  t.it("puts a plugin whose commits could not be read under could not check, never up to date", function()
    local rows = view.rows(
      { { plugin = "oil", message = "could not fetch: gone", failed = true } },
      { { name = "oil" } },
      {}
    )

    t.eq({ "could not check" }, titles(rows))
  end)

  t.it("marks only the rows of a plugin with new commits as ones to update", function()
    local rows = view.rows({ { plugin = "oil", commits = 1, log = { { rev = "abc", subject = "fix" } } } }, {
      { name = "oil" },
      { name = "flash" },
    }, {})

    t.eq({ true, true, nil }, { rows[2].updatable, rows[3].updatable, rows[#rows].updatable })
  end)
end)
