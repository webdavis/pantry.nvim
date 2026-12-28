local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

local show = function(ranges, timeout, buf)
  n.exec_lua(
    [[
      local ranges, timeout, buf = ...
      _G.highlights = _G.highlights or require("pantry.autoreload.highlight").new()
      _G.highlights.show(buf or vim.api.nvim_get_current_buf(), ranges, timeout)
    ]],
    ranges,
    timeout,
    buf
  )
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

  t.it("a new reload replaces the buffer's earlier highlight", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "a", "b", "c", "d" })
    show({ { 2, 2 } }, 1500)

    show({ { 4, 4 } }, 1500)

    eq({ 4 }, highlighted())
  end)

  t.it("a reload that only removed lines clears the earlier highlight", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "a", "b", "c" })
    show({ { 2, 2 } }, 1500)

    show({}, 1500)

    eq({}, highlighted())
  end)

  t.it("a reload leaves the highlight of another buffer", function()
    local other = n.api.nvim_create_buf(true, false)
    n.api.nvim_buf_set_lines(other, 0, -1, false, { "x" })
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "a", "b" })
    show({ { 2, 2 } }, 1500)

    show({ { 1, 1 } }, 1500, other)

    eq({ 2 }, highlighted())
  end)

  t.it("a changed line shows over text that another plugin highlights", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "alpha", "beta" })
    n.exec_lua([[
      vim.api.nvim_set_hl(0, "Other", { bg = 0xabcdef, ctermbg = 3 })
      vim.api.nvim_buf_set_extmark(0, vim.api.nvim_create_namespace("other"), 0, 0, { end_col = 5, hl_group = "Other" })
      require("pantry.autoreload.highlight").define()
    ]])

    show({ { 1, 2 } }, 1500)

    n.command("redraw")
    eq(n.fn.screenattr(2, 1), n.fn.screenattr(1, 1))
  end)

  t.it("a changed line shows over a line highlight that sets its own text color", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "alpha", "beta" })
    n.exec_lua([[
      vim.api.nvim_set_hl(0, "Heading", { fg = 0x111111, bg = 0xabcdef, ctermfg = 0, ctermbg = 3 })
      vim.api.nvim_buf_set_extmark(0, vim.api.nvim_create_namespace("other"), 0, 0, { line_hl_group = "Heading" })
      require("pantry.autoreload.highlight").define()
    ]])

    show({ { 1, 2 } }, 1500)

    n.command("redraw")
    eq(n.fn.screenattr(2, 1), n.fn.screenattr(1, 1))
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

  t.it("the default link goes away again, also after a colorscheme", function()
    n.exec_lua([[require("pantry.autoreload.highlight").define()]])
    n.command("colorscheme habamax")

    n.exec_lua([[require("pantry.autoreload.highlight").undefine()]])

    eq({}, group())
  end)

  t.it("the highlight shows in a colour mode where DiffChange draws nothing", function()
    n.command("set notermguicolors | highlight DiffChange ctermbg=NONE cterm=NONE")
    n.exec_lua([[require("pantry.autoreload.highlight").define()]])
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "a", "b" })

    show({ { 1, 1 } }, 1500)
    eq("DiffAdd", group().link)

    n.command("highlight DiffChange ctermbg=3")
    show({ { 1, 1 } }, 1500)
    eq("DiffChange", group().link)
  end)

  t.it("your own look for the highlight stays when a line changes", function()
    n.api.nvim_set_hl(0, "PantryAutoreloadChange", { link = "Visual" })
    n.exec_lua([[require("pantry.autoreload.highlight").define()]])
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "a", "b" })

    show({ { 1, 1 } }, 1500)

    eq("Visual", group().link)
  end)
end)
