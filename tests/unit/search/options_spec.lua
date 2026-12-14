local t = require("test.testutil")
local options = require("pantry.search.options")
local eq = t.eq

t.describe("search options", function()
  t.it("every piece has a default, and what you pass wins", function()
    eq({
      position = true,
      hints = false,
      numbers = false,
      badge = false,
      scrollbar = false,
      folds = true,
      preview = true,
      complete = false,
      wrap_notice = true,
      list = true,
      scope = { syntax = true, here = true },
      skip = { "qf" },
      native_count = false,
    }, options.resolve({}))
    local mine =
      options.resolve({ hints = true, scrollbar = { min_width = 120 }, scope = { here = false }, badge = true })
    eq({
      true,
      true,
      { min_width = 120, min_height = 10 },
      { syntax = true, here = false },
    }, { mine.hints, mine.badge, mine.scrollbar, mine.scope })
    eq({ false, false }, { options.resolve({ scrollbar = false }).scrollbar, options.resolve({ scope = false }).scope })
    eq({ min_width = 80, min_height = 10 }, options.resolve({ scrollbar = true }).scrollbar)
    eq({ min_width = 80, min_height = 4 }, options.resolve({ scrollbar = { min_height = 4 } }).scrollbar)
  end)

  t.it("toggle() restores the configured map size when the scrollbar comes back on", function()
    local config, kept = options.resolve({ scrollbar = { min_width = 120 } }), {}
    options.toggle(config, "scrollbar", kept)

    options.toggle(config, "scrollbar", kept)

    eq({ min_width = 120, min_height = 10 }, config.scrollbar)
  end)

  t.it("toggle() uses the defaults when enabling a scrollbar that started disabled", function()
    local off = options.resolve({ scrollbar = false })

    options.toggle(off, "scrollbar", {})

    eq({ min_width = 80, min_height = 10 }, off.scrollbar)
  end)

  local starts = {
    position = true,
    badge = false,
    hints = false,
    numbers = false,
    scrollbar = false,
    folds = true,
  }

  for piece, default in pairs(starts) do
    t.it("toggle() flips " .. piece .. " and brings it back", function()
      local config, kept = options.resolve({}), {}
      local on = default ~= false

      local first = options.toggle(config, piece, kept)
      local flipped = config[piece] ~= false
      local second = options.toggle(config, piece, kept)

      eq({ not on, not on, on, default }, { first, flipped, second, config[piece] })
    end)
  end

  t.it("a wrong option fails at once, naming its full path", function()
    local fails = function(opts, path)
      local ok, err = pcall(options.resolve, opts)
      eq({ false, true }, { ok, err:find(path, 1, true) ~= nil })
    end
    fails({ hints = "false" }, "pantry.search.hints")
    fails({ scrollbar = "off" }, "pantry.search.scrollbar")
    fails({ scrollbar = { min_width = "80" } }, "pantry.search.scrollbar.min_width")
    fails({ scrollbar = { min_height = -1 } }, "pantry.search.scrollbar.min_height")
    fails({ scrollbar = { min_height = math.huge } }, "pantry.search.scrollbar.min_height")
    fails({ scrollbar = { size = 1 } }, "pantry.search.scrollbar.size")
    fails({ scope = { here = 1 } }, "pantry.search.scope.here")
    fails({ scope = { block = true } }, "pantry.search.scope.block")
    fails({ hint = true }, "pantry.search.hint")
    fails({ enabled = "yes" }, "pantry.search.enabled")
    eq(false, options.resolve({ enabled = true, scrollbar = true, scope = false }).scope)
  end)

  t.it("skip takes a list of filetypes in place of the default one", function()
    eq({ "help" }, options.resolve({ skip = { "help" } }).skip)
    eq({}, options.resolve({ skip = {} }).skip)
    t.matches("pantry%.search%.skip: expected a list of filetypes", t.pcall_err(options.resolve, { skip = "qf" }))
    t.matches("pantry%.search%.skip: expected a list of filetypes", t.pcall_err(options.resolve, { skip = { 1 } }))
  end)

  t.it("options that are not a table fail, naming the jar", function()
    t.matches("pantry%.search: expected table, got string", t.pcall_err(options.resolve, "hints"))
  end)

  t.it("names an invalid non-string key in its nested option path", function()
    local opts = { scrollbar = { [true] = 20 } }

    local err = t.pcall_err(options.resolve, opts)

    t.matches("pantry%.search%.scrollbar%.true: expected a known option", err)
  end)

  for _, piece in ipairs({ "complete", "scope", "hint" }) do
    t.it("toggle() rejects " .. piece .. " because it is not a display piece", function()
      local search = require("pantry.search")

      local err = t.pcall_err(search.toggle, piece)

      t.matches("piece: expected one of position, badge, hints, numbers, folds, scrollbar", err)
    end)
  end

  t.it("toggle() requires a display piece name", function()
    local search = require("pantry.search")

    local err = t.pcall_err(search.toggle)

    t.matches("piece: expected one of position, badge, hints, numbers, folds, scrollbar", err)
  end)
end)
