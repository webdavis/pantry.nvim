local t = require("test.testutil")
local options = require("pantry.search.options")
local eq = t.eq

t.describe("search options", function()
  t.it("every piece has a default, and what you pass wins", function()
    eq({
      position = true,
      hints = false,
      numbers = false,
      badge = true,
      map = { min_width = 80, min_height = 10 },
      folds = true,
      preview = true,
      complete = true,
      wrap = true,
      list = true,
      scope = { syntax = true, here = true },
    }, options.resolve({}))
    local mine = options.resolve({ hints = true, map = { min_width = 120 }, scope = { here = false }, badge = false })
    eq({
      true,
      false,
      { min_width = 120, min_height = 10 },
      { syntax = true, here = false },
    }, { mine.hints, mine.badge, mine.map, mine.scope })
    eq({ false, false }, { options.resolve({ map = false }).map, options.resolve({ scope = false }).scope })
    eq({ min_width = 80, min_height = 10 }, options.resolve({ map = true }).map)
  end)

  t.it("toggle() turns a piece off and back on as it was", function()
    local config, kept = options.resolve({ map = { min_width = 120 } }), {}
    eq({ true, true }, { options.toggle(config, "hints", kept), config.hints })
    eq({ false, false }, { options.toggle(config, "hints", kept), config.hints })
    eq({ false, false }, { options.toggle(config, "map", kept), config.map })
    eq({ true, { min_width = 120, min_height = 10 } }, { options.toggle(config, "map", kept), config.map })
    local off = options.resolve({ map = false })
    options.toggle(off, "map", {})
    eq({ min_width = 80, min_height = 10 }, off.map)
  end)

  local starts = {
    position = true,
    badge = true,
    hints = false,
    numbers = false,
    map = { min_width = 80, min_height = 10 },
    folds = true,
  }

  for piece, default in pairs(starts) do
    t.it("toggle() flips " .. piece .. " and brings it back", function()
      local config, kept = options.resolve({}), {}
      local on = default ~= false
      eq({ not on, not on }, { options.toggle(config, piece, kept), config[piece] ~= false })
      eq({ on, default }, { options.toggle(config, piece, kept), config[piece] })
    end)
  end

  t.it("a wrong option fails at once, naming its full path", function()
    local fails = function(opts, path)
      local ok, err = pcall(options.resolve, opts)
      eq({ false, true }, { ok, err:find(path, 1, true) ~= nil })
    end
    fails({ hints = "false" }, "pantry.search.hints")
    fails({ map = "off" }, "pantry.search.map")
    fails({ map = { min_width = "80" } }, "pantry.search.map.min_width")
    fails({ map = { min_height = -1 } }, "pantry.search.map.min_height")
    fails({ map = { min_height = math.huge } }, "pantry.search.map.min_height")
    fails({ map = { size = 1 } }, "pantry.search.map.size")
    fails({ scope = { here = 1 } }, "pantry.search.scope.here")
    fails({ scope = { block = true } }, "pantry.search.scope.block")
    fails({ hint = true }, "pantry.search.hint")
    fails({ enabled = "yes" }, "pantry.search.enabled")
    eq(false, options.resolve({ enabled = true, map = true, scope = false }).scope)
  end)

  t.it("options that are not a table fail, naming the jar", function()
    t.matches("pantry%.search: expected table, got string", t.pcall_err(options.resolve, "hints"))
  end)

  t.it("names an invalid non-string key in its nested option path", function()
    local opts = { map = { [true] = 20 } }

    local err = t.pcall_err(options.resolve, opts)

    t.matches("pantry%.search%.map%.true: expected a known option", err)
  end)
end)
