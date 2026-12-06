local t = require("test.testutil")
local guard = require("pantry.yamlect.guard")
local eq = t.eq

local loop = function()
  while true do
  end
end

t.describe("yamlect guard", function()
  local previous_hook

  t.before_each(function()
    previous_hook = { debug.gethook() }
  end)

  t.after_each(function()
    debug.sethook(unpack(previous_hook))
  end)

  t.it("passes arguments and preserves nils in the results", function()
    local echo = function(...)
      return ...
    end

    local results = { guard.run(echo, nil, "yaml", 3) }

    eq({ true, nil, "yaml", 3 }, results)
  end)

  t.it("stops an infinite loop at the step limit", function()
    local ok, problem = guard.run(loop)

    eq(false, ok)
    eq("step limit exceeded", problem)
  end)

  t.it("reports a step limit even when the callback catches it", function()
    local ok, problem = guard.run(function()
      return pcall(function()
        while true do
        end
      end)
    end)

    eq(false, ok)
    eq("step limit exceeded", problem)
  end)

  t.it("restores the original hook after a successful callback", function()
    local hook = function() end
    debug.sethook(hook, "r", 1234)

    guard.run(function() end)
    local restored = { debug.gethook() }

    eq({ hook, "r", 1234 }, restored)
  end)

  t.it("restores the original hook after a callback raises", function()
    local hook = function() end
    debug.sethook(hook, "c", 1234)

    local ok, problem = guard.run(function()
      error("bad rule", 0)
    end)
    local restored = { debug.gethook() }

    eq(false, ok)
    eq("bad rule", problem)
    eq({ hook, "c", 1234 }, restored)
  end)

  t.it("removes its hook when a loop trips the limit with no previous hook", function()
    debug.sethook()

    guard.run(loop)
    local hook = debug.gethook()

    eq(nil, hook)
  end)

  t.it("restores the hook when a callback uses nearly the full budget", function()
    local hook = function() end
    debug.sethook(hook, "", 117)

    for limit = 999981, 999987 do
      local protected, ok, problem = pcall(guard.run, function()
        for _ = 1, limit do
        end
        error("late failure", 0)
      end)
      local restored = { debug.gethook() }
      debug.sethook(hook, "", 117)

      eq(true, protected)
      eq(false, ok)
      eq(true, problem == "late failure" or problem == "step limit exceeded")
      eq({ hook, "", 117 }, restored)
    end
  end)

  t.it("does not resume rule execution after a protected call trips the limit", function()
    local continued = false

    local ok, problem = guard.run(function()
      for _ = 1, 2 do
        pcall(function()
          for _ = 1, 1000000 do
          end
        end)
        continued = true
      end
    end)

    eq(false, ok)
    eq("step limit exceeded", problem)
    eq(false, continued)
  end)

  t.it("returns a readable diagnostic when a callback raises a non-string error", function()
    local ok, problem = guard.run(function()
      error({}, 0)
    end)

    eq(false, ok)
    eq("Lua code raised a non-string error", problem)
  end)

  t.it("runs a native callback that has no Lua bytecode", function()
    local ok, result = guard.run(type, {})

    eq(true, ok)
    eq("table", result)
  end)

  t.it("restores the hook when a guarded callback tries to yield", function()
    local hook = function() end
    debug.sethook(hook, "", 117)
    local thread = coroutine.create(function()
      return guard.run(function()
        coroutine.yield()
      end)
    end)

    local resumed, ok, problem = coroutine.resume(thread)
    local restored = { debug.gethook() }
    debug.sethook(hook, "", 117)

    eq(true, resumed)
    eq(false, ok)
    eq("guarded Lua may not yield", problem)
    eq({ hook, "", 117 }, restored)
  end)
end)
