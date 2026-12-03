local t = require("test.testutil")
local Queue = require("pantry.parsers.queue")
local eq = t.eq

local make_sut = function()
  local sut = { installs = {}, started = {}, timers = {}, messages = {}, built = false }
  sut.queue = Queue.new({
    install = function(language)
      table.insert(sut.installs, language)
    end,
    is_built = function()
      return sut.built
    end,
    start = function(buf)
      table.insert(sut.started, buf)
      table.sort(sut.started)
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
      end
    end,
  })
  sut.tick = function()
    local timer = table.remove(sut.timers, 1)
    timer.fn()
    return timer.ms
  end
  return sut
end

t.describe("parsers queue", function()
  t.it("several buffers asking for the same language cause one install", function()
    local sut = make_sut()

    sut.queue.add(1, "python")
    sut.queue.add(2, "python")

    eq({ "python" }, sut.installs)
  end)

  t.it("every buffer waiting for a parser is started once it is built, checked every 500 ms", function()
    local sut = make_sut()
    sut.queue.add(1, "python")
    sut.queue.add(2, "python")
    eq(500, sut.tick())
    eq({}, sut.started)
    sut.built = true

    local waited = sut.tick()

    eq(500, waited)
    eq({ 1, 2 }, sut.started)
    eq(0, #sut.timers)
  end)

  t.it("a buffer forgotten while it waits is not started", function()
    local sut = make_sut()
    sut.queue.add(1, "python")
    sut.queue.add(2, "python")

    sut.queue.forget(2)
    sut.built = true
    sut.tick()

    eq({ 1 }, sut.started)
  end)

  t.it("the queue gives up after 60 checks, and a later buffer can ask again", function()
    local sut = make_sut()
    sut.queue.add(1, "python")

    for _ = 1, 60 do
      sut.tick()
    end

    eq(0, #sut.timers)
    sut.queue.add(2, "python")
    eq({ "python", "python" }, sut.installs)
  end)

  t.it("an install says it is running, with no percent", function()
    local sut = make_sut()

    sut.queue.add(1, "python")
    sut.queue.add(2, "python")

    eq({ { { text = "installing python…", status = "running" } } }, sut.messages)
  end)

  t.it("the message says the parser is installed, at 100 percent, once it is built", function()
    local sut = make_sut()
    sut.queue.add(1, "python")

    sut.built = true
    sut.tick()

    eq({
      {
        { text = "installing python…", status = "running" },
        { text = "python installed", status = "success", percent = 100 },
      },
    }, sut.messages)
  end)

  t.it("the message says the parser did not install when the queue gives up", function()
    local sut = make_sut()
    sut.queue.add(1, "python")

    for _ = 1, 60 do
      sut.tick()
    end

    eq({ text = "python did not install", status = "failed" }, sut.messages[1][2])
  end)

  t.it("closing the queue cancels every pending parser check", function()
    local sut = make_sut()
    sut.queue.add(1, "python")
    sut.queue.add(2, "rust")

    sut.queue.close()

    eq({}, sut.timers)
  end)

  t.it("a closed queue starts nothing and reports nothing once the parser is built", function()
    local sut = make_sut()
    sut.queue.add(1, "python")
    local check = table.remove(sut.timers, 1).fn

    sut.queue.close()
    sut.built = true
    check()

    eq({ {}, 2, 0 }, { sut.started, #sut.messages[1], #sut.timers })
  end)

  t.it("a closed queue ends the message of each install as cancelled", function()
    local sut = make_sut()
    sut.queue.add(1, "python")

    sut.queue.close()

    eq({ text = "no longer waiting for python", status = "cancel" }, sut.messages[1][2])
  end)

  t.it("an install that has ended is not cancelled when the queue closes", function()
    local sut = make_sut()
    sut.queue.add(1, "python")
    sut.built = true
    sut.tick()

    sut.queue.close()

    eq("success", sut.messages[1][#sut.messages[1]].status)
  end)
end)
