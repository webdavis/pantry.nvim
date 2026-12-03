local t = require("test.testutil")
local eq = t.eq

t.describe("foyer time", function()
  local MINUTE, HOUR, DAY = 60, 3600, 86400

  t.it("a short time counts the largest whole unit", function()
    local short = require("pantry.foyer.time").short
    eq(
      { "now", "2m", "1h", "3d", "2w", "3mo", "2y" },
      vim.tbl_map(short, { 30, 2 * MINUTE, HOUR, 3 * DAY, 15 * DAY, 90 * DAY, 800 * DAY })
    )
  end)

  t.it("a long time reads as words", function()
    local long = require("pantry.foyer.time").long
    eq({
      "just now",
      "20 min ago",
      "1 hour ago",
      "3 hours ago",
      "yesterday",
      "2 days ago",
      "last week",
      "2 weeks ago",
      "last month",
    }, vim.tbl_map(long, { 30, 20 * MINUTE, HOUR, 3 * HOUR, DAY + HOUR, 2 * DAY, 8 * DAY, 15 * DAY, 40 * DAY }))
    eq({ "3 months ago", "last year", "2 years ago" }, vim.tbl_map(long, { 90 * DAY, 400 * DAY, 800 * DAY }))
  end)
end)
