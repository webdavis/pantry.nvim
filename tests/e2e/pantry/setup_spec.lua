local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

local is_loaded = function(name)
  return n.exec_lua("return " .. ("package.loaded[%q] ~= nil"):format(name))
end

t.describe("pantry", function()
  Helpers.new_child()

  t.it("setup() turns on a named module", function()
    n.exec_lua([[require("pantry").setup({ rsi = {} })]])
    Helpers.type_keys(":abc", "<C-b>")
    eq(3, n.fn.getcmdpos())
  end)

  t.it("setup() passes module options through", function()
    n.exec_lua([[require("pantry").setup({ rsi = { keys = { ["<C-b>"] = false } } })]])
    Helpers.type_keys(":abc", "<C-b>")
    eq(1, n.fn.getcmdpos())
  end)

  t.it("setup() leaves a module off when enabled is false", function()
    n.exec_lua([[require("pantry").setup({ rsi = { enabled = false } })]])
    eq(false, is_loaded("pantry.rsi"))
  end)

  t.it("setup() never loads a module that is not named", function()
    n.exec_lua([[require("pantry").setup({})]])
    eq(false, is_loaded("pantry.rsi"))
  end)

  t.it("setup() loads any module name that resolves", function()
    n.exec_lua([[
    package.preload["pantry.fake"] = function()
      return { setup = function(opts) _G.fake_opts = opts end }
    end
    require("pantry").setup({ fake = { answer = 42 } })
  ]])
    eq(42, n.exec_lua("return _G.fake_opts.answer"))
  end)

  t.it("setup() lets the messages jar record what a later jar prints while it starts", function()
    local m = Helpers.messaging()
    m.with_ui()
    n.exec_lua([[
      package.preload["pantry.fake"] = function()
        return { setup = function() vim.cmd.echomsg("'fake started'") end }
      end
    ]])

    n.exec_lua([[require("pantry").setup({ fake = {}, messages = { keys = { ["<leader>nh"] = "history" } } })]])

    t.matches("^%d%d:%d%d:%d%d info echomsg fake started$", m.history()[1])
  end)

  t.it("checkhealth pantry lists the modules that are on", function()
    n.exec_lua([[require("pantry").setup({ rsi = {}, linelimit = { enabled = false } })]])
    n.command("checkhealth pantry")
    local report = table.concat(n.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
    eq(true, report:find("rsi is on", 1, true) ~= nil)
    eq(false, report:find("linelimit", 1, true) ~= nil)
  end)

  t.it("setup() names an option of the wrong type and loads no jar", function()
    local bad = function(config, pattern)
      t.matches(pattern, t.pcall_err(n.exec_lua, "require('pantry').setup(...)", config))
    end
    bad("rsi", "pantry: expected table, got string")
    bad({ jumps = {}, rsi = true }, "pantry%.rsi: expected table, got boolean")
    bad({ jumps = {}, rsi = { enabled = "no" } }, "pantry%.rsi%.enabled: expected boolean, got string")
    eq(false, is_loaded("pantry.jumps"))
  end)

  t.it("checkhealth pantry reports a linelimit turned off by disable() as off", function()
    n.exec_lua([[require("pantry").setup({ linelimit = {} })]])
    n.exec_lua([[require("pantry.linelimit").disable()]])
    n.command("checkhealth pantry")
    local report = table.concat(n.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
    eq(true, report:find("linelimit is set up and off", 1, true) ~= nil)
  end)

  t.it("checkhealth pantry never calls a jar without is_enabled on", function()
    n.exec_lua([[
      package.preload["pantry.fake"] = function()
        return { setup = function() end }
      end
      require("pantry").setup({ fake = {} })
    ]])
    n.command("checkhealth pantry")
    local report = table.concat(n.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
    eq(true, report:find("fake is set up, state unknown", 1, true) ~= nil)
    eq(nil, report:find("fake is on", 1, true))
  end)

  t.it("checkhealth pantry says when pantry.setup set up no jar", function()
    n.command("checkhealth pantry")
    local report = table.concat(n.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
    eq(true, report:find("No jars were set up through pantry.setup", 1, true) ~= nil)
  end)
end)
