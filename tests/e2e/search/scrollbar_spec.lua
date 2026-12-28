local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

t.describe("search scrollbar float", function()
  Helpers.new_child([[
    local cache = require("pantry.search.cache").new()
    cache.attach()
    _G.search_scrollbar = require("pantry.search.scrollbar").new(cache.win)
  ]])

  local show = function(cells)
    n.exec_lua([[_G.search_scrollbar.show(vim.api.nvim_get_current_win(), ...)]], cells)
  end

  local floats = function()
    return vim.tbl_filter(function(win)
      return n.api.nvim_win_get_config(win).relative ~= ""
    end, n.api.nvim_list_wins())
  end

  t.it("show() opens a one-column float down the right edge of the window", function()
    n.api.nvim_set_option_value("lines", 6, {})
    n.api.nvim_set_option_value("columns", 40, {})
    show({ "track", "match", "track", "current" })
    n.command("redraw")
    local float = floats()[1]
    local config = n.api.nvim_win_get_config(float)
    eq({ "win", 1, 4, false }, { config.relative, config.width, config.height, config.focusable })
    eq({ 1, 40 }, n.fn.win_screenpos(float))
    eq(true, n.api.nvim_get_current_win() ~= float)
  end)

  t.it("stays one column wide when 'winborder' gives every float a border", function()
    n.api.nvim_set_option_value("columns", 40, {})
    n.api.nvim_set_option_value("winborder", "rounded", {})

    show({ "track", "match", "track", "current" })
    n.command("redraw")

    eq({ 1, 40 }, n.fn.win_screenpos(floats()[1]))
  end)

  t.it("show() colours the track, the thumb and the ticks", function()
    show({ "track", "thumb", "match", "current" })
    local buf = n.api.nvim_win_get_buf(floats()[1])
    eq({ " ", " ", " ", " " }, n.api.nvim_buf_get_lines(buf, 0, -1, false))
    local coloured = {}
    for _, mark in ipairs(n.api.nvim_buf_get_extmarks(buf, -1, 0, -1, { details = true })) do
      coloured[mark[2] + 1] = mark[4].hl_group
    end
    eq({
      "PantrySearchScrollbarTrack",
      "PantrySearchScrollbarThumb",
      "PantrySearchScrollbar",
      "PantrySearchScrollbarCurrent",
    }, coloured)
  end)

  t.it("show() again repaints the same float", function()
    show({ "track", "match", "track", "current" })
    show({ "match", "track" })
    eq(1, #floats())
    eq(2, n.api.nvim_win_get_config(floats()[1]).height)
    local buf = n.api.nvim_win_get_buf(floats()[1])
    eq(2, #n.api.nvim_buf_get_extmarks(buf, -1, 0, -1, {}))
  end)

  t.it("show() leaves a scrollbar that has not changed alone", function()
    show({ "track", "match" })
    local buf = n.api.nvim_win_get_buf(floats()[1])
    local tick = n.api.nvim_buf_get_changedtick(buf)
    show({ "track", "match" })
    eq(tick, n.api.nvim_buf_get_changedtick(buf))
  end)

  t.it("hide() closes the float", function()
    show({ "track", "match" })
    local buf = n.api.nvim_win_get_buf(floats()[1])
    n.exec_lua([[_G.search_scrollbar.hide(vim.api.nvim_get_current_win())]])
    eq(0, #floats())
    eq(false, n.api.nvim_buf_is_valid(buf))
    n.exec_lua([[_G.search_scrollbar.hide(vim.api.nvim_get_current_win())]])
  end)

  t.it("the float closes with the window it belongs to", function()
    n.command("split")
    show({ "track", "match" })
    eq(1, #floats())
    n.command("close")
    eq(0, #floats())
  end)
end)
