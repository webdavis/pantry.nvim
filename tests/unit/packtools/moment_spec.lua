local t = require("test.testutil")

local moment = require("pantry.packtools.adapters.moment")

local probe = function(found)
  return {
    started = function()
      return found.started or false
    end,
    screen = function()
      return found.screen or false
    end,
  }
end

local counter = function()
  local count = { runs = 0 }
  count.run = function()
    count.runs = count.runs + 1
  end
  return count
end

t.describe("packtools moment", function()
  t.after_each(function()
    moment.stop()
  end)

  t.it("runs at once with no screen, so a command given with -c sees the late plugins", function()
    local runs = 0

    moment.arm(function()
      runs = runs + 1
    end)

    t.eq(1, runs)
  end)

  t.it("ignores SafeState during a startup prompt and runs once after VimEnter", function()
    local startup = { screen = true }
    local count = counter()

    moment.arm(count.run, probe(startup))
    vim.api.nvim_exec_autocmds("SafeState", {})
    local before = count.runs
    startup.started = true
    vim.api.nvim_exec_autocmds("SafeState", {})
    vim.api.nvim_exec_autocmds("SafeState", {})

    t.eq({ 0, 1 }, { before, count.runs })
  end)

  t.it("runs at once when Neovim has finished starting", function()
    local count = counter()

    moment.arm(count.run, probe({ screen = true, started = true }))

    t.eq(1, count.runs)
  end)

  t.it("keeps only the latest wait when it is armed twice", function()
    local first, second = counter(), counter()

    local startup = { screen = true }
    moment.arm(first.run, probe(startup))
    moment.arm(second.run, probe(startup))
    startup.started = true
    vim.api.nvim_exec_autocmds("SafeState", {})

    t.eq({ 0, 1 }, { first.runs, second.runs })
  end)
end)
