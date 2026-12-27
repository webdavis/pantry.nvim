local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.config")
end

t.describe("keytools config", function()
  t.it("checks normal, visual and operator-pending mode, records nothing and lints clashes by default", function()
    local config = make_sut()

    local options = config.resolve(nil)

    t.eq({ modes = { "n", "x", "o" }, record = false, lint = { "clash" } }, {
      modes = options.modes,
      record = options.record,
      lint = options.lint,
    })
  end)

  t.it("leaves the prefix menu off, with a pause of 300 ms and no excluded key, by default", function()
    local config = make_sut()

    local options = config.resolve(nil)

    t.eq({ false, 300, {} }, { options.menu, options.pause, options.exclude })
  end)

  t.it("settles a list that shows at once for 80 ms by default", function()
    local config = make_sut()

    local options = config.resolve(nil)

    t.eq(80, options.settle)
  end)

  t.it("defaults to alphabetical keys and allows usage sections without changing the sort", function()
    local config = make_sut()

    local options = config.resolve(nil)

    local sections = config.resolve({ order = { groups = true } })
    t.eq({ false, "alpha", true, "alpha" }, {
      options.order.groups,
      options.order.sort,
      sections.order.groups,
      sections.order.sort,
    })
    t.eq({ days = 30, rarely = 5 }, options.usage)
  end)

  t.it("shows shorter-way hints by default", function()
    local config = make_sut()

    local options = config.resolve(nil)

    t.eq(true, options.hints)
  end)

  t.it("draws key names as symbols by default", function()
    local config = make_sut()

    local options = config.resolve(nil)

    t.eq(true, options.symbols)
  end)

  t.it("checks only the modes given", function()
    local config = make_sut()

    local options = config.resolve({ modes = { "t" } })

    t.eq({ "t" }, options.modes)
  end)

  t.it("rejects modes that are not a list, naming the option", function()
    local config = make_sut()

    local ok, problem = pcall(config.resolve, { modes = "n" })

    t.eq(false, ok)
    t.matches("pantry%.keytools%.modes: expected a list of modes", problem)
  end)

  t.it("rejects a mode it cannot read, naming its place in the list", function()
    local config = make_sut()

    local ok, problem = pcall(config.resolve, { modes = { "n", "v" } })

    t.eq(false, ok)
    t.matches('pantry%.keytools%.modes%[2%]: expected one of "n", "x", "o", "i", "t"', problem)
  end)

  t.it("rejects options that are not a table", function()
    local config = make_sut()

    local ok, problem = pcall(config.resolve, true)

    t.eq(false, ok)
    t.matches("pantry%.keytools: expected table", problem)
  end)

  t.it("rejects a record option that is not a boolean, naming the option", function()
    local config = make_sut()

    local ok, problem = pcall(config.resolve, { record = "yes" })

    t.eq(false, ok)
    t.matches("pantry%.keytools%.record: expected boolean", problem)
  end)

  t.it("rejects a lint option that is not a list, naming the option", function()
    local config = make_sut()

    local ok, problem = pcall(config.resolve, { lint = "clash" })

    t.eq(false, ok)
    t.matches("pantry%.keytools%.lint: expected a list of check names", problem)
  end)

  t.it("rejects a lint check it does not know, naming its place in the list", function()
    local config = make_sut()

    local ok, problem = pcall(config.resolve, { lint = { "wait", "typo" } })

    t.eq(false, ok)
    t.matches(
      'pantry%.keytools%.lint%[2%]: expected one of "builtin", "clash", "replaced", "undescribed", "wait"',
      problem
    )
  end)

  t.it("rejects a menu option that is not a boolean, naming the option", function()
    local config = make_sut()

    local ok, problem = pcall(config.resolve, { menu = "yes" })

    t.eq(false, ok)
    t.matches("pantry%.keytools%.menu: expected boolean", problem)
  end)

  t.it("allows no clash by default, and rejects an allow list that is not a list of written keys", function()
    local config = make_sut()
    local problem = function(allow)
      return select(2, pcall(config.resolve, { allow = allow }))
    end

    t.eq({}, config.resolve({}).allow)
    t.matches("pantry%.keytools%.allow: expected a list of keys", problem("<leader>x"))
    t.matches("pantry%.keytools%.allow%[1%]: expected string", problem({ 1 }))
    t.eq(true, (pcall(config.resolve, { allow = { "<leader>x" } })))
  end)
end)
