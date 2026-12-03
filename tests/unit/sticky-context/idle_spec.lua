local t = require("test.testutil")
local Idle = require("pantry.sticky-context.read.idle")
local Timer = require("tests.helpers.idle_timer")
local leaks = require("tests.helpers.leaks")

local make_sut

t.describe("sticky-context idle facts", function()
  leaks.fail_on_survivors()

  t.it("waits for the cursor to rest even while it moves within one function", function()
    local idle, timer, refreshed = make_sut(function(request, done)
      done(request.author)
    end)
    idle.get(1, "parse", { author = "Stephen" }, 10)
    timer.advance(60)

    idle.get(1, "parse", { author = "Stephen" }, 11)
    timer.advance(79)
    local before_rest = idle.get(1, "parse", nil, 11)
    timer.advance(1)
    local after_rest = idle.get(1, "parse", nil, 11)

    t.eq(nil, before_rest)
    t.eq("Stephen", after_rest)
    t.eq({ 1 }, refreshed)
  end)
end)

make_sut = function(read)
  local timer = leaks.track(Timer.new(), "timer")
  local refreshed = {}
  local idle = leaks.track(Idle.new({
    defer = timer.defer,
    read = read,
    changed = function(window)
      refreshed[#refreshed + 1] = window
    end,
  }), "idle facts")
  return idle, timer, refreshed
end
