local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

local SOURCE = {
  "def test_totals():",
  "    subtotal = 10",
  "    tax = 2",
  "    total = subtotal + tax",
  "    assert total == 12",
  "    assert subtotal < total",
  "    assert tax < total",
  "    assert subtotal > tax",
  "    assert subtotal > 0",
  "    assert tax > 0",
  "",
}

local JAVASCRIPT = {
  "describe('prices', () => {",
  "  test('adds tax', () => {",
  "    const net = 10",
  "    const tax = 2",
  "    if (tax > 0) {",
  "      const total = net + tax",
  "      expect(total).toBe(12)",
  "      expect(net).toBeLessThan(total)",
  "      expect(tax).toBeLessThan(total)",
  "    }",
  "  })",
  "})",
}

local function write_result(report, status)
  n.exec_lua(
    [[
    local path, status = ...
    local payload = { results = { tests = { { name = 'test_totals', filePath = 'test_totals.py', status = status } } } }
    vim.fn.writefile({ vim.json.encode(payload) }, path .. '.new')
    assert(vim.uv.fs_rename(path .. '.new', path))
  ]],
    report,
    status
  )
end

local PASSED, FAILED = "\u{f0c3} \u{f00c}", "\u{f0c3} \u{f00d}"
local STALE = FAILED .. " stale"

local function header_shows(label, opening, count)
  return n.exec_lua(
    [[
    local label, opening, count = ...
    local whole = function(text)
      local at = 1
      while true do
        local from, to = text:find(label, at, true)
        if not from then
          return false
        end
        local rest = text:sub(to + 1)
        if rest == "" or rest:match("^ ·") or rest:match("^ *\n") or rest:match("^ *$") or rest:match("^  ") or rest:match("^ ▼") then
          return true
        end
        at = to + 1
      end
    end
    return vim.wait(1500, function()
      local matches = 0
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        if vim.w[win].pantry_sticky_context then
          local text = table.concat(vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false), "\n")
          if whole(text) and (not opening or text:find(opening, 1, true)) then
            matches = matches + 1
          end
        end
      end
      return matches == count
    end, 10)
  ]],
    label,
    opening or false,
    count or 1
  )
end

local function make_sut(failed)
  local project = n.exec_lua(
    [[
    local project = vim.fn.tempname()
    local dir = project .. '/.pwe'
    vim.fn.mkdir(dir, 'p')
    assert(vim.fn.writefile(..., project .. '/test_totals.py') == 0)
    local report_dir = vim.uv.fs_realpath(dir)
    vim.o.eventignore = 'CursorMoved,CursorMovedI,WinScrolled'
    local callbacks = {}
    vim.uv.new_fs_event = function()
      local watcher = {}
      function watcher:start(path, _, changed)
        if vim.uv.fs_realpath(path) == report_dir then
          callbacks[self] = changed
        end
        return true
      end
      function watcher:close()
        callbacks[self] = nil
      end
      return watcher
    end
    _G.deliver_report_watch = function()
      for _, changed in pairs(callbacks) do
        changed(nil, 'ctrf-report.json', { rename = true })
      end
    end
    return project
  ]],
    SOURCE
  )
  local report = project .. "/.pwe/ctrf-report.json"
  write_result(report, "failed")
  n.exec_lua(
    [[
    vim.cmd.edit(... .. '/test_totals.py')
    vim.wo.scrolloff = 0
    vim.fn.winrestview({ topline = 5, lnum = 10 })
    vim.api.nvim_exec_autocmds('User', { pattern = 'PantryFocus' })
  ]],
    project
  )
  assert(header_shows(failed or FAILED), "The header did not show the initial failure")
  return report
end

t.describe("sticky-context test reports", function()
  Helpers.new_child([[require('pantry.sticky-context').setup()]])

  t.it("refreshes a test result on a delivered report event without an editor refresh", function()
    local report = make_sut()

    write_result(report, "passed")
    n.exec_lua([[deliver_report_watch()]])

    t.eq(true, header_shows(PASSED))
  end)

  t.it("words the test result without icons when icons are off", function()
    n.exec_lua([[require('pantry.sticky-context').setup({ icons = false })]])
    local report = make_sut("test ✗")

    write_result(report, "passed")
    n.exec_lua([[deliver_report_watch()]])

    t.eq(true, header_shows("test ✓"))
  end)

  t.it("refreshes a test result after scroll rest when the report event is lost", function()
    local report = make_sut()

    write_result(report, "passed")
    n.exec_lua([[
      vim.o.eventignore = ''
      vim.api.nvim_exec_autocmds('WinScrolled', {})
    ]])

    t.eq(true, header_shows(PASSED))
  end)

  t.it("finds the first report when its folder is created after setup", function()
    local project = n.exec_lua(
      [[
      local project = vim.fn.tempname()
      vim.fn.mkdir(project, 'p')
      local file = project .. '/test_totals.py'
      assert(vim.fn.writefile(..., file) == 0)
      vim.cmd.edit(file)
      vim.wo.scrolloff = 0
      vim.fn.winrestview({ topline = 5, lnum = 10 })
      vim.api.nvim_exec_autocmds('WinScrolled', {})
      vim.wait(200, function() return false end, 10)
      return project
    ]],
      SOURCE
    )

    n.fn.mkdir(project .. "/.pwe")
    write_result(project .. "/.pwe/ctrf-report.json", "passed")

    t.eq(true, header_shows(PASSED, "test_totals"))
  end)

  t.it("marks a failure stale in every stationary split of the edited buffer", function()
    local report = n.exec_lua(
      [[
      local project = vim.fn.tempname()
      vim.fn.mkdir(project .. '/.pwe', 'p')
      local file = project .. '/test_totals.py'
      assert(vim.fn.writefile(..., file) == 0)
      vim.cmd.edit(file)
      vim.cmd.split()
      for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if vim.api.nvim_win_get_config(win).relative == '' then
          vim.api.nvim_win_call(win, function()
            vim.wo.scrolloff = 0
            vim.fn.winrestview({ topline = 5, lnum = 10 })
          end)
        end
      end
      vim.api.nvim_exec_autocmds('WinEnter', {})
      return project .. '/.pwe/ctrf-report.json'
    ]],
      SOURCE
    )
    write_result(report, "failed")
    t.eq(true, header_shows(FAILED, "test_totals", 2))

    n.exec_lua([[
      vim.api.nvim_buf_set_lines(0, 1, 2, false, { '    subtotal = 11' })
      vim.api.nvim_exec_autocmds('TextChanged', { buffer = 0 })
    ]])

    t.eq(true, header_shows(STALE, "test_totals", 2))
  end)

  t.it("shows a JUnit result on the pinned test block in JavaScript", function()
    n.exec_lua(
      [[
      local project = vim.fn.tempname()
      vim.fn.mkdir(project .. '/.pwe', 'p')
      local file = project .. '/prices.test.js'
      assert(vim.fn.writefile(..., file) == 0)
      assert(vim.fn.writefile({
        '<testsuites><testsuite><testcase classname="prices.test.js" name="prices &gt; adds tax"/>',
        '</testsuite></testsuites>',
      }, project .. '/.pwe/junit.xml') == 0)
      vim.cmd.edit(file)
      vim.wo.scrolloff = 0
    ]],
      JAVASCRIPT
    )

    n.fn.winrestview({ topline = 6, lnum = 9 })
    n.exec_lua([[vim.api.nvim_exec_autocmds('WinScrolled', {})]])

    t.eq(true, header_shows(PASSED, "test('adds tax'"))
  end)
end)
