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
    waiting = function()
      return found.waiting or false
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

  t.it("waits for the first SafeState while a screen starts up, and runs once", function()
    local count = counter()

    moment.arm(count.run, probe({ screen = true }))
    local before = count.runs
    vim.api.nvim_exec_autocmds("SafeState", {})
    vim.api.nvim_exec_autocmds("SafeState", {})

    t.eq({ 0, 1 }, { before, count.runs })
  end)

  t.it("runs at once when Neovim has finished starting", function()
    local count = counter()

    moment.arm(count.run, probe({ screen = true, started = true }))

    t.eq(1, count.runs)
  end)

  t.it("runs when the screen opens if a message waits for Press ENTER, before any key is read", function()
    local count = counter()

    moment.arm(count.run, probe({ screen = true, waiting = true }))
    vim.api.nvim_exec_autocmds("UIEnter", {})
    local at_screen = count.runs
    vim.api.nvim_exec_autocmds("SafeState", {})

    t.eq({ 1, 1 }, { at_screen, count.runs })
  end)

  t.it("waits for SafeState when the screen opens with no message waiting", function()
    local count = counter()

    moment.arm(count.run, probe({ screen = true }))
    vim.api.nvim_exec_autocmds("UIEnter", {})

    t.eq(0, count.runs)
  end)

  t.it("keeps only the latest wait when it is armed twice", function()
    local first, second = counter(), counter()

    moment.arm(first.run, probe({ screen = true }))
    moment.arm(second.run, probe({ screen = true }))
    vim.api.nvim_exec_autocmds("SafeState", {})

    t.eq({ 0, 1 }, { first.runs, second.runs })
  end)
end)
