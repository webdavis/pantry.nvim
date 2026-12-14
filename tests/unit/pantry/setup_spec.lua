local t = require("test.testutil")
local pantry = require("pantry")

local NAMES = { "stand_in", "broken", "also_broken", "alpha", "bravo", "charlie", "kilo", "xray", "messages", "delta" }

local stand_in = function(name, jar)
  package.loaded["pantry." .. name] = jar
end

local recording = function(names)
  local started = {}
  for _, name in ipairs(names) do
    stand_in(name, {
      setup = function()
        table.insert(started, name)
      end,
    })
  end
  return started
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

  t.it("sets up the jars in alphabetical order by name", function()
    local started = recording({ "xray", "charlie", "alpha", "kilo", "bravo" })

    pantry.setup({ xray = {}, charlie = {}, alpha = {}, kilo = {}, bravo = {} })

    t.eq({ "alpha", "bravo", "charlie", "kilo", "xray" }, started)
  end)

  t.it("sets up messages before every other jar", function()
    local started = recording({ "xray", "messages", "alpha" })

    pantry.setup({ xray = {}, messages = {}, alpha = {} })

    t.eq({ "messages", "alpha", "xray" }, started)
  end)

  t.it("sets up the same jars in the same order on each setup, however their table was built", function()
    local names = { "xray", "messages", "charlie", "alpha", "kilo", "bravo", "delta" }
    local started = recording(names)
    local small, grown = {}, {}
    for i = 1, 64 do
      grown["unused" .. i] = true
    end
    for _, name in ipairs(names) do
      small[name] = {}
      grown[name] = {}
    end
    for i = 1, 64 do
      grown["unused" .. i] = nil
    end

    pantry.setup(small)
    pantry.setup(grown)

    t.eq(vim.list_slice(started, 1, #names), vim.list_slice(started, #names + 1))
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

  t.it("turns off a jar that was on when its new setup fails", function()
    local disabled = false
    local jar = {
      setup = function() end,
      disable = function()
        disabled = true
      end,
    }
    stand_in("stand_in", jar)
    pantry.setup({ stand_in = {} })
    jar.setup = function()
      error("bad option", 0)
    end

    pcall(pantry.setup, { stand_in = {} })

    t.eq(true, disabled)
    t.eq(nil, pantry.enabled.stand_in)
  end)

  t.it("turns off a jar whose first setup fails partway", function()
    local disabled = false
    stand_in("stand_in", {
      setup = function()
        error("bad option", 0)
      end,
      disable = function()
        disabled = true
      end,
    })

    pcall(pantry.setup, { stand_in = {} })

    t.eq(true, disabled)
  end)

  t.describe("with a disable that fails", function()
    local make_sut = function()
      local jar = {
        setup = function() end,
        disable = function()
          error("disable broke", 0)
        end,
      }
      stand_in("broken", jar)
      stand_in("stand_in", { setup = function() end })
      pantry.setup({ broken = {} })
      return jar
    end

    t.it("reports both errors of a jar whose setup fails and sets up the others", function()
      local jar = make_sut()
      jar.setup = function()
        error("bad option", 0)
      end

      local _, err = pcall(pantry.setup, { broken = {}, stand_in = {} })

      t.eq("pantry.setup failed:\nbroken: bad option\nbroken: disable broke", err)
      t.eq({ broken = nil, stand_in = true }, { broken = pantry.enabled.broken, stand_in = pantry.enabled.stand_in })
    end)

    t.it("reports the error of a jar turned off and sets up the others", function()
      make_sut()

      local _, err = pcall(pantry.setup, { broken = { enabled = false }, stand_in = {} })

      t.eq("pantry.setup failed:\nbroken: disable broke", err)
      t.eq({ broken = nil, stand_in = true }, { broken = pantry.enabled.broken, stand_in = pantry.enabled.stand_in })
    end)
  end)
end)
