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

  t.it("counts uses over 30 days with fewer than 5 as rare, and orders rows by group, then by key", function()
    local config = make_sut()

    local options = config.resolve(nil)

    t.eq({ { days = 30, rarely = 5 }, { groups = true, sort = "alpha" } }, { options.usage, options.order })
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

  t.it("rejects a pause that is not a whole number of milliseconds from 0 to 5000, naming the option", function()
    local config = make_sut()

    local results = vim.tbl_map(function(pause)
      local ok, problem = pcall(config.resolve, { pause = pause })
      return ok or problem:match("pantry%.keytools%.pause: expected a whole number from 0 to 5000") ~= nil
    end, { 0, 5000, -1, 5001, 1.5, "300" })

    t.eq({ true, true, true, true, true, true }, results)
    t.eq(false, (pcall(config.resolve, { pause = 5001 })))
  end)

  t.it("rejects a settle that is not a whole number of milliseconds from 0 to 1000, naming the option", function()
    local config = make_sut()

    local results = vim.tbl_map(function(settle)
      local ok, problem = pcall(config.resolve, { settle = settle })
      return ok or problem:match("pantry%.keytools%.settle: expected a whole number from 0 to 1000") ~= nil
    end, { 0, 1000, -1, 1001, 0.5, "80" })

    t.eq({ true, true, true, true, true, true }, results)
    t.eq({ true, false }, { (pcall(config.resolve, { settle = 1000 })), (pcall(config.resolve, { settle = 1001 })) })
  end)

  t.it("rejects an exclude option that is not a list of written keys, naming its place in the list", function()
    local config = make_sut()

    local not_list = select(2, pcall(config.resolve, { exclude = "g" }))
    local not_key = select(2, pcall(config.resolve, { exclude = { "g", 1 } }))

    t.matches("pantry%.keytools%.exclude: expected a list of keys", not_list)
    t.matches("pantry%.keytools%.exclude%[2%]: expected string", not_key)
  end)

  t.it(
    "rejects a usage option that is not a table of whole days, a rare count and a file, naming the option",
    function()
      local config = make_sut()
      local problem = function(usage)
        return select(2, pcall(config.resolve, { usage = usage }))
      end

      t.matches("pantry%.keytools%.usage: expected table", problem(30))
      t.matches("pantry%.keytools%.usage%.days: expected a whole number from 1 to 365", problem({ days = 0 }))
      t.matches("pantry%.keytools%.usage%.days: expected a whole number from 1 to 365", problem({ days = 366 }))
      t.matches("pantry%.keytools%.usage%.rarely: expected a whole number from 1 to 1000", problem({ rarely = 1001 }))
      t.matches("pantry%.keytools%.usage%.file: expected string", problem({ file = true }))
      t.eq(true, (pcall(config.resolve, { usage = { days = 365, rarely = 1, file = "/u.json" } })))
    end
  )

  t.it("rejects an order that is not a table of a groups boolean and a sort name, naming the option", function()
    local config = make_sut()
    local problem = function(order)
      return select(2, pcall(config.resolve, { order = order }))
    end

    t.matches("pantry%.keytools%.order: expected table", problem("use"))
    t.matches("pantry%.keytools%.order%.groups: expected boolean", problem({ groups = 1 }))
    t.matches('pantry%.keytools%.order%.sort: expected "alpha" or "use"', problem({ sort = "time" }))
    t.eq(true, (pcall(config.resolve, { order = { groups = false, sort = "use" } })))
  end)

  t.it("rejects a hints option that is not a boolean, naming the option", function()
    local config = make_sut()

    local ok, problem = pcall(config.resolve, { hints = "yes" })

    t.eq(false, ok)
    t.matches("pantry%.keytools%.hints: expected boolean", problem)
  end)

  t.it("rejects symbols that are not on, off or a table of key names to text, naming the option", function()
    local config = make_sut()
    local problem = function(symbols)
      return select(2, pcall(config.resolve, { symbols = symbols }))
    end

    t.matches("pantry%.keytools%.symbols: expected a boolean or a table of key names to text", problem("yes"))
    t.matches("pantry%.keytools%.symbols%.Space: expected string", problem({ Space = 1 }))
    t.eq(true, (pcall(config.resolve, { symbols = { Space = "SPC", ["C-"] = "^" } })))
  end)

  t.it("names no group by default, and rejects groups that are not a table of prefixes to names", function()
    local config = make_sut()
    local problem = function(groups)
      return select(2, pcall(config.resolve, { groups = groups }))
    end

    t.eq({}, config.resolve({}).groups)
    t.matches("pantry%.keytools%.groups: expected table", problem("git"))
    t.matches("pantry%.keytools%.groups%.<leader>g: expected string", problem({ ["<leader>g"] = 1 }))
    t.eq(true, (pcall(config.resolve, { groups = { ["<leader>g"] = "git" } })))
  end)

  t.it("gives no key an icon by default, and rejects icons that are not a glyph and an optional colour", function()
    local config = make_sut()
    local problem = function(icons)
      return select(2, pcall(config.resolve, { icons = icons }))
    end

    t.eq({}, config.resolve({}).icons)
    t.matches("pantry%.keytools%.icons: expected table", problem("G"))
    t.matches(
      "pantry%.keytools%.icons%.<leader>g: expected a glyph and an optional highlight group",
      problem({
        ["<leader>g"] = "G",
      })
    )
    t.matches(
      "pantry%.keytools%.icons%.<leader>g: expected a glyph and an optional highlight group",
      problem({
        ["<leader>g"] = { "G", 1 },
      })
    )
    t.eq(true, (pcall(config.resolve, { icons = { ["<leader>g"] = { "G", "Keyword" }, ["<leader>a"] = { "A" } } })))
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
