local t = require("test.testutil")
local pantry = require("pantry")

local NAMES = { "stand_in", "broken", "also_broken" }

local stand_in = function(name, jar)
  package.loaded["pantry." .. name] = jar
end

local failing = function(message, tried)
  return {
    setup = function()
      table.insert(tried, message)
      error(message, 0)
    end,
  }
end

t.describe("pantry.setup", function()
  t.after_each(function()
    for _, name in ipairs(NAMES) do
      package.loaded["pantry." .. name] = nil
      pantry.enabled[name] = nil
    end
  end)

  t.it("turns off a jar that has no disable without an error", function()
    stand_in("stand_in", { setup = function() end })
    pantry.setup({ stand_in = {} })

    pantry.setup({ stand_in = { enabled = false } })

    t.eq(nil, pantry.enabled.stand_in)
  end)

  t.it("sets up every jar when one jar fails", function()
    local tried = {}
    stand_in("broken", failing("no parser", tried))
    stand_in("also_broken", failing("no plugin", tried))

    pcall(pantry.setup, { broken = {}, also_broken = {} })

    table.sort(tried)
    t.eq({ "no parser", "no plugin" }, tried)
  end)

  t.it("raises one error that names each failed jar with its message", function()
    stand_in("broken", failing("no parser", {}))
    stand_in("also_broken", failing("no plugin", {}))

    local _, err = pcall(pantry.setup, { broken = {}, also_broken = {} })

    t.eq("pantry.setup failed:\nalso_broken: no plugin\nbroken: no parser", err)
  end)

  t.it("shows an error that is not a string as its contents", function()
    stand_in("broken", failing({ code = 1 }, {}))

    local _, err = pcall(pantry.setup, { broken = {} })

    t.eq("pantry.setup failed: broken: { code = 1 }", (err:gsub("%s+", " ")))
  end)
end)
