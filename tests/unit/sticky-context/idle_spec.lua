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

  t.it("drops an answer from a function the cursor left", function()
    local reading = {}
    local idle, timer, refreshed = make_sut(function(name, done)
      reading[name] = done
    end)
    idle.get(1, "parse", "parse")
    timer.advance(80)

    idle.get(1, "render", "render")
    reading.parse("old parse")
    timer.advance(80)
    reading.render("new render")
    local current = idle.get(1, "render")
    local abandoned = idle.get(1, "parse", "parse")

    t.eq({ 1 }, refreshed)
    t.eq("new render", current)
    t.eq(nil, abandoned)
  end)

  t.it("uses the stored answer when returning to a function", function()
    local idle, timer = make_sut(function(value, done)
      done(value)
    end)
    idle.get(1, "parse", "Stephen")
    timer.advance(80)
    idle.get(1, "render", "Katherine")
    timer.advance(80)

    local answer = idle.get(1, "parse", "new author")

    t.eq("Stephen", answer)
  end)

  t.it("clears stored answers and abandons work on reset", function()
    local reading = {}
    local idle, timer, refreshed = make_sut(function(name, done)
      reading[name] = done
    end)
    idle.get(1, "parse", "parse")
    idle.get(2, "render", "render")
    timer.advance(80)
    reading.parse("Stephen")
    idle.get(3, "draw", "draw")

    idle.clear()
    reading.render("old render")
    timer.advance(80)
    local answer = idle.get(1, "parse", "parse")

    t.eq(nil, answer)
    t.eq(nil, reading.draw)
    t.eq({ 1 }, refreshed)
  end)

  t.it("does not start a queued read after reset", function()
    local started = {}
    local idle, timer = make_sut(function(value)
      started[#started + 1] = value
    end)
    idle.get(1, "parse", "parse")
    timer.queue(80)

    idle.clear()
    timer.flush()

    t.eq({}, started)
  end)

  t.it("does not retain the first answer after visiting hundreds of functions", function()
    local idle, timer = make_sut(function(value, done)
      done(value)
    end)

    for key = 1, 300 do
      idle.get(1, key, key)
      timer.advance(80)
    end
    local latest = idle.get(1, 300)
    local earliest = idle.get(1, 1, 1)

    t.eq(300, latest)
    t.eq(nil, earliest)
  end)

  t.it("evicts answers for a superseded revision without evicting another buffer", function()
    local idle, timer = make_sut(function(value, done)
      done(value)
    end)
    idle.get(1, "parse:1", "first parse", nil, 17, 1)
    idle.get(2, "render:1", "render", nil, 23, 1)
    timer.advance(80)

    idle.get(1, "parse:2", "second parse", nil, 17, 2)
    timer.advance(80)
    local current = idle.get(1, "parse:2", nil, nil, 17, 2)
    local other = idle.get(2, "render:1", nil, nil, 23, 1)
    local superseded = idle.get(1, "parse:1", "first parse", nil, 17, 1)

    t.eq("second parse", current)
    t.eq("render", other)
    t.eq(nil, superseded)
  end)
end)

make_sut = function(read)
  local timer = leaks.track(Timer.new(), "timer")
  local refreshed = {}
  local idle = leaks.track(
    Idle.new({
      defer = timer.defer,
      read = read,
      changed = function(window)
        refreshed[#refreshed + 1] = window
      end,
    }),
    "idle facts"
  )
  return idle, timer, refreshed
end
