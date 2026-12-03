local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

t.describe("search wrap notice", function()
  Helpers.new_child([[_G.wrap = require("pantry.search.wrap").new({})]])

  local announce = function(direction)
    n.exec_lua(
      [[
    _G.notices = {}
    vim.notify = function(message, level)
      table.insert(_G.notices, { message, level })
    end
    _G.wrap.announce(0, { row = 0, col = 4, end_col = 7 }, ...)
  ]],
      direction
    )
    return n.exec_lua("return _G.notices")
  end

  local flashes = function()
    local marks = n.api.nvim_buf_get_extmarks(0, -1, 0, -1, { details = true })
    return vim.tbl_map(function(mark)
      return { mark[3], mark[4].end_col, mark[4].hl_group }
    end, marks)
  end

  t.it("announce() says which way the search wrapped", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "one foo" })
    local warn = n.exec_lua("return vim.log.levels.WARN")
    eq({ { "Search hit the bottom and continued at the top", warn } }, announce("top"))
    eq({ { "Search hit the top and continued at the bottom", warn } }, announce("bottom"))
  end)

  t.it("announce() flashes the landing match for a moment", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "one foo" })
    announce("top")
    eq({ { 4, 7, "PantrySearchWrap" } }, flashes())
    n.exec_lua("vim.wait(400)")
    eq({}, flashes())
  end)

  t.it("disable() clears an active wrap flash immediately", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "foo", "x", "foo" })
    n.exec_lua([[vim.notify = function() end; require("pantry.search").setup({ map = false })]])
    Helpers.type_keys("/foo<CR>")
    n.exec_lua([[require("pantry.search").next()]])
    eq({ { 0, 3, "PantrySearchWrap" } }, flashes())

    n.exec_lua([[require("pantry.search").disable()]])

    eq({}, flashes())
  end)

  t.it("a counted repeat warns and flashes the match it lands on after wrapping", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "foo", "  foo", "foo" })
    n.exec_lua([[
      _G.notices = {}
      vim.notify = function(message)
        table.insert(_G.notices, message)
      end
      require("pantry.search").setup({ map = false })
    ]])
    Helpers.type_keys("/foo<CR>")
    n.api.nvim_win_set_cursor(0, { 3, 0 })
    n.command("redraw")

    Helpers.type_keys("2n")

    eq({ "Search hit the bottom and continued at the top" }, n.exec_lua("return _G.notices"))
    eq({ { 2, 5, "PantrySearchWrap" } }, flashes())
  end)

  t.it("a counted repeat warns when a full lap ends at the same match", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "foo", "x", "foo" })
    n.exec_lua([[
      _G.notices = {}
      vim.notify = function(message)
        table.insert(_G.notices, message)
      end
      require("pantry.search").setup({ map = false })
    ]])
    Helpers.type_keys("/foo<CR>")

    Helpers.type_keys("2n")

    eq({ "Search hit the bottom and continued at the top" }, n.exec_lua("return _G.notices"))
  end)

  t.it("follow() announces a wrap between two places of the cursor", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "foo", "x", "foo" })
    n.exec_lua([[
    _G.notices = {}
    vim.notify = function(message)
      table.insert(_G.notices, message)
    end
    local view = { matches = { { row = 0, col = 0, end_col = 3 }, { row = 2, col = 0, end_col = 3 } } }
    local wrap = _G.wrap
    vim.api.nvim_win_set_cursor(0, { 3, 0 })
    wrap.follow(0, view, "down")
    wrap.follow(0, view, "down")
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    wrap.follow(0, view, "down")
    vim.api.nvim_win_set_cursor(0, { 2, 0 })
    wrap.follow(0, nil)
  ]])
    eq({ "Search hit the bottom and continued at the top" }, n.exec_lua("return _G.notices"))
    eq({ { 0, 3, "PantrySearchWrap" } }, flashes())
  end)
end)
