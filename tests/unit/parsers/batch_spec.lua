local t = require("test.testutil")
local new_batch = require("pantry.parsers.batch")
local eq = t.eq

local batch = function(languages, deps)
  local job = new_batch(languages, deps)
  job.start()
  return job.stop
end

local make_sut = function()
  local sut = { installs = {}, installed = {}, timers = {}, messages = {} }
  sut.deps = {
    install = function(languages, on_done)
      table.insert(sut.installs, languages)
      sut.finish = on_done
    end,
    installed = function()
      return sut.installed
    end,
    defer = function(fn, ms)
      local timer = { fn = fn, ms = ms }
      table.insert(sut.timers, timer)
      return function()
        for i, pending in ipairs(sut.timers) do
          if pending == timer then
            table.remove(sut.timers, i)
            break
          end
        end
      end
    end,
    progress = function()
      sut.messages[#sut.messages + 1] = {}
      local updates = sut.messages[#sut.messages]
      return function(text, status, percent)
        table.insert(updates, { text = text, status = status, percent = percent })
        if status == "running" and sut.on_running then
          sut.on_running()
        end
      end
    end,
  }
  sut.tick = function()
    local timer = table.remove(sut.timers, 1)
    timer.fn()
    return timer.ms
  end
  return sut
end

t.describe("parsers batch", function()
  t.it("a batch is handed to the installer once and says how many of its parsers are installed", function()
    local sut = make_sut()
    sut.installed = { "lua", "markdown" }

    batch({ "lua", "python", "rust", "go" }, sut.deps)

    eq({ { "lua", "python", "rust", "go" } }, sut.installs)
    eq({ { { text = "installing parsers 1 of 4", status = "running", percent = 25 } } }, sut.messages)
  end)

  t.it("the count goes up as parsers are installed, checked every 500 ms", function()
    local sut = make_sut()
    batch({ "lua", "python", "rust", "go" }, sut.deps)
    sut.installed = { "python", "go", "rust" }

    local waited = sut.tick()

    eq(500, waited)
    eq({
      {
        { text = "installing parsers 0 of 4", status = "running", percent = 0 },
        { text = "installing parsers 3 of 4", status = "running", percent = 75 },
      },
    }, sut.messages)
    eq(1, #sut.timers)
  end)

  t.it("the batch ends by saying how many parsers are installed once the installer succeeds", function()
    local sut = make_sut()
    batch({ "lua", "python" }, sut.deps)
    sut.installed = { "python", "lua" }
    sut.tick()
    eq("running", sut.messages[1][#sut.messages[1]].status)

    sut.finish(nil, true)
    sut.tick()

    eq({ text = "2 parsers installed", status = "success", percent = 100 }, sut.messages[1][#sut.messages[1]])
    eq(0, #sut.timers)
  end)

  t.it("a batch whose installer fails is failed even with every parser present", function()
    local sut = make_sut()
    batch({ "lua", "python" }, sut.deps)
    sut.installed = { "python", "lua" }

    sut.finish(nil, false)
    sut.tick()

    eq({ text = "2 of 2 parsers installed", status = "failed", percent = 100 }, sut.messages[1][2])
  end)

  t.it("a batch whose parsers are all installed shows nothing", function()
    local sut = make_sut()
    sut.installed = { "lua", "python" }

    batch({ "lua", "python" }, sut.deps)

    eq({}, sut.messages)
    eq({ { "lua", "python" } }, sut.installs)
  end)

  t.it("a batch that ends with parsers missing names them, as failed", function()
    local sut = make_sut()
    sut.installed = { "lua" }
    batch({ "lua", "python", "rust", "go" }, sut.deps)
    sut.installed = { "lua", "python" }

    sut.finish()
    sut.tick()

    eq({ text = "2 of 4 parsers installed, missing: rust, go", status = "failed", percent = 50 }, sut.messages[1][2])
    eq(0, #sut.timers)
  end)

  t.it("the message is left alone while the count stays the same", function()
    local sut = make_sut()
    batch({ "lua", "python" }, sut.deps)

    sut.tick()

    eq(1, #sut.messages[1])
    eq(1, #sut.timers)
  end)

  t.it("stopping a batch cancels its pending progress check", function()
    local sut = make_sut()
    local stop = batch({ "lua", "python" }, sut.deps)

    stop()

    eq({}, sut.timers)
  end)

  t.it("stopping from a progress update leaves no pending batch check", function()
    local sut = make_sut()
    local stop = batch({ "lua", "python" }, sut.deps)
    sut.installed = { "lua" }
    sut.on_running = stop

    sut.tick()

    eq({}, sut.timers)
  end)

  t.it("a stopped batch reports nothing more", function()
    local sut = make_sut()
    local stop = batch({ "lua", "python" }, sut.deps)
    local check = table.remove(sut.timers, 1).fn

    stop()
    sut.installed = { "python", "lua" }
    check()

    eq({ 2, 0 }, { #sut.messages[1], #sut.timers })
  end)

  t.it("a stopped batch ends its message as cancelled", function()
    local sut = make_sut()
    local stop = batch({ "lua", "python" }, sut.deps)

    stop()

    eq({ text = "no longer waiting for parsers", status = "cancel" }, sut.messages[1][2])
  end)

  t.it("a batch that has ended is not cancelled when it is stopped", function()
    local sut = make_sut()
    local stop = batch({ "lua", "python" }, sut.deps)
    sut.finish()
    sut.tick()

    stop()

    eq("failed", sut.messages[1][#sut.messages[1]].status)
  end)
end)
