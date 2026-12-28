local t = require("test.testutil")
local Unlocked = require("pantry.sticky-context.read.unlocked")
local Timer = require("tests.helpers.idle_timer")

local make_sut

t.describe("sticky-context changes while Neovim lets nothing change", function()
  t.it("makes a change at once when Neovim lets it", function()
    local unlocked, _, seen = make_sut()

    unlocked.run(1, seen.change, "first")

    t.eq({ { 1, "first" } }, seen.done)
  end)

  t.it("tries again after each rest until Neovim lets it, and then stops", function()
    local unlocked, timer, seen = make_sut()
    seen.locked = true
    unlocked.run(1, seen.change, "first")
    timer.advance(80)
    local while_locked = { seen.tries, #seen.done }

    seen.locked = false
    timer.advance(80)
    timer.advance(80)

    t.eq({ 2, 0 }, while_locked)
    t.eq({ 3, { { 1, "first" } } }, { seen.tries, seen.done })
  end)

  t.it("makes only the latest change for one key", function()
    local unlocked, timer, seen = make_sut()
    seen.locked = true
    unlocked.run(1, seen.change, "old")
    unlocked.run(2, seen.change, "other")
    seen.locked = false

    unlocked.run(1, seen.change, "new")
    timer.advance(80)

    t.eq({ { 1, "new" }, { 2, "other" } }, seen.done)
  end)

  t.it("drops the changes that wait when it is cleared", function()
    local unlocked, timer, seen = make_sut()
    seen.locked = true
    unlocked.run(1, seen.change)
    unlocked.run(2, seen.change)
    seen.locked = false

    unlocked.clear()
    timer.advance(80)

    t.eq({}, seen.done)
  end)

  t.it("lets every other error through", function()
    local unlocked = make_sut()

    t.matches(
      "no such window",
      t.pcall_err(unlocked.run, 1, function()
        error("no such window")
      end)
    )
  end)
end)

make_sut = function()
  local timer = Timer.new()
  local seen = { locked = false, tries = 0, done = {} }
  seen.change = function(key, detail)
    seen.tries = seen.tries + 1
    if seen.locked then
      error("Vim:E565: Not allowed to change text or change window")
    end
    seen.done[#seen.done + 1] = { key, detail }
  end
  return Unlocked.new(timer.defer), timer, seen
end
