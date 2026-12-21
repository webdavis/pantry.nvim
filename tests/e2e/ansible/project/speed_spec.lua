local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local project = require("tests.helpers.ansible_project")
local n = Helpers.n

-- The bound is three times what the jar aims for, so a busy machine does not fail the test, while reading the whole
-- project again, which took 200 ms and more, does.
local BUSY_MS = 150

-- Gives the longest time the editor was busy, in milliseconds, while run went and for settle_ms after.
local busiest = function(run, settle_ms)
  return n.exec_lua(
    [[
    local run, settle = ...
    local longest, last, ticking = 0, vim.uv.hrtime(), true
    local tick
    tick = function()
      local now = vim.uv.hrtime()
      longest, last = math.max(longest, (now - last) / 1e6), now
      if ticking then
        vim.defer_fn(tick, 1)
      end
    end
    tick()
    loadstring(run)()
    vim.wait(settle, function() return false end, 1)
    ticking = false
    tick()
    return longest
  ]],
    run,
    settle_ms or 0
  )
end

local least = function(times, measure)
  local found = math.huge
  for _ = 1, times do
    found = math.min(found, measure())
  end
  return found
end

local below = function(bound, ms)
  if ms >= bound then
    error(("took %d ms, more than %d ms"):format(ms, bound), 2)
  end
end

t.describe("ansible in a project of 231 files", function()
  Helpers.new_child()

  t.it("gf on a role answers quickly", function()
    local root = project.large()
    ansible.setup()
    local site = root .. "/site.yml"
    n.command("edit " .. site)
    n.fn.cursor(4, 7)
    n.feed("gf")

    local ms = least(3, function()
      n.command("edit " .. site)
      n.fn.cursor(4, 7)
      return busiest("vim.api.nvim_feedkeys('gf', 'mx', false)")
    end)

    below(BUSY_MS, ms)
  end)

  t.it("opening a file and editing it keep the editor busy only briefly", function()
    ansible.setup()
    local opening = least(3, function()
      local first = project.large() .. "/roles/role1/tasks/t1.yml"
      vim.fn.writefile(vim.list_extend({ "- debug: msg={{ nowhere }}" }, vim.fn.readfile(first)), first)
      return busiest(([[
        vim.cmd.edit(%q)
        vim.wait(10000, function() return #vim.diagnostic.get(0) > 0 end, 1)
      ]]):format(first))
    end)
    local editing = least(3, function()
      return busiest(
        [[
        vim.api.nvim_buf_set_lines(0, 0, 0, false, { "- debug: msg={{ nowhere }}" })
        vim.api.nvim_exec_autocmds("TextChanged", { buffer = 0 })
      ]],
        600
      )
    end)

    below(BUSY_MS, opening)
    below(BUSY_MS, editing)
  end)

  t.it("completion after an edit answers quickly", function()
    local root = project.large()
    ansible.setup()
    n.command("edit " .. root .. "/roles/role1/tasks/t1.yml")
    n.fn.cursor(6, 12)
    n.exec_lua("vim.wait(10000, function() return require('pantry.ansible').completions() ~= nil end, 10)")

    local ms = least(3, function()
      return busiest([[
        vim.api.nvim_buf_set_lines(0, 0, 0, false, { "- debug: msg=x" })
        vim.api.nvim_win_set_cursor(0, { 7, 12 })
        require("pantry.ansible").completions()
      ]])
    end)

    below(BUSY_MS, ms)
  end)
end)
