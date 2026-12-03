local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

local show = function(ranges, timeout)
  n.exec_lua([[require("pantry.autoreload.highlight").new(vim.hl.range).show(0, ...)]], ranges, timeout)
end

local highlighted = function()
  return n.exec_lua([[
    local rows = {}
    for _, mark in ipairs(vim.api.nvim_buf_get_extmarks(0, -1, 0, -1, { details = true })) do
      if mark[4].hl_group == "PantryAutoreloadChange" then
        for row = mark[2] + 1, mark[4].end_row do
          rows[#rows + 1] = row
        end
      end
    end
    return rows
  ]])
end

local fake_clock = function()
  n.exec_lua([[
    _G.timers = {}
    vim.defer_fn = function(callback, ms)
      table.insert(_G.timers, { callback = callback, ms = ms })
    end
  ]])
end

local pass_time = function()
  return n.exec_lua([[
    local waited = {}
    for _, timer in ipairs(_G.timers) do
      timer.callback()
      waited[#waited + 1] = timer.ms
    end
    return waited
  ]])
end

local group = function()
  return n.api.nvim_get_hl(0, { name = "PantryAutoreloadChange" })
end

t.describe("autoreload highlight", function()
  Helpers.new_child()

  t.it("the lines in each range are highlighted", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "a", "b", "c", "d", "e" })
    show({ { 2, 2 }, { 4, 5 } }, 1500)
    eq({ 2, 4, 5 }, highlighted())
  end)

  t.it("the highlight goes away after the timeout", function()
    fake_clock()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "a", "b", "c" })
    show({ { 2, 3 } }, 200)
    eq({ { 200 }, {} }, { pass_time(), highlighted() })
  end)

  t.it("the highlight group links to DiffChange until you set it", function()
    n.exec_lua([[require("pantry.autoreload.highlight").define()]])
    eq({ default = true, link = "DiffChange" }, group())
  end)
end)
