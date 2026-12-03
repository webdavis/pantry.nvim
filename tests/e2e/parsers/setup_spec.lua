local t = require("test.testutil")
local Helpers = require("tests.helpers")
local p = require("tests.helpers.parsers")
local n = Helpers.n
local eq = t.eq

t.describe("parsers setup", function()
  Helpers.new_child()

  t.it("setup installs ensure_installed once and turns treesitter on by filetype", function()
    p.hold_timers()

    p.setup({ ensure_installed = { "bash", "go" } }, { "python" }, { "bash" })

    eq(true, p.highlighted(p.open("c")))
    eq(false, p.highlighted(p.open("checkhealth")))
    eq({ { "bash", "go" } }, p.installs())
    eq({ { 1, "installing parsers 1 of 2", "running" } }, p.progress())
  end)

  t.it("setup installs a missing parser and turns on the buffers still waiting once it is built", function()
    p.hold_timers()
    p.unbuild("python")
    p.setup({}, { "python" })
    local kept, deleted = p.open("python"), p.open("python")
    eq({ { "python" } }, p.installs())
    eq({ { 1, "installing python…", "running" } }, p.progress())
    n.command("bdelete! " .. deleted)
    p.build()

    local waited = p.tick()

    eq(500, waited)
    eq({ true, false }, { p.highlighted(kept), p.highlighted(deleted) })
    eq({ 1, "python installed", "success" }, p.progress()[2])
  end)

  t.it("a buffer whose filetype changes while it waits is not started with the old parser", function()
    p.hold_timers()
    p.unbuild("python")
    p.setup({}, { "python" })
    local buf = p.open("python")

    n.api.nvim_set_option_value("filetype", "checkhealth", { buf = buf })
    p.build()
    p.tick()

    eq(false, p.highlighted(buf))
  end)

  t.it("setting up again leaves no buffer waiting on the earlier setup", function()
    p.hold_timers()
    p.unbuild("python")
    p.setup({}, { "python" })
    local buf = p.open("python")

    p.setup({ ignore = { python = true } }, { "python" })
    p.build()
    p.tick()

    eq(false, p.highlighted(buf))
  end)

  t.it("disable stops attaching parsers and is_enabled reports it", function()
    p.setup({}, {})
    local before = p.is_enabled()

    n.exec_lua("require('pantry.parsers').disable()")

    eq({ true, false, false }, { before, p.is_enabled(), p.highlighted(p.open("c")) })
  end)

  t.it("setup names the option it rejects and installs nothing", function()
    local rejected = function(opts)
      return n.exec_lua(
        [==[
        package.loaded["nvim-treesitter"] = { install = function() error("installed") end }
        local ok, err = pcall(require("pantry.parsers").setup, ...)
        return not ok and err:match("pantry%.parsers[%w_.%[%]]*") or nil
      ]==],
        opts
      )
    end

    eq({
      "pantry.parsers.ensure_installed",
      "pantry.parsers.ensure_installed",
      "pantry.parsers.ignore",
      "pantry.parsers.progress",
    }, {
      rejected({ ensure_installed = "all" }),
      rejected({ ensure_installed = { "lua", 3 } }),
      rejected({ ignore = { "checkhealth" } }),
      rejected({ progress = "yes" }),
    })
    eq(false, p.is_enabled())
  end)

  t.it("setup without nvim-treesitter fails and keeps the earlier setup", function()
    p.setup({}, {})
    n.exec_lua([[
      package.loaded["nvim-treesitter"] = nil
      package.preload["nvim-treesitter"] = function()
        error("nvim-treesitter is missing")
      end
    ]])

    local message = t.pcall_err(n.exec_lua, "require('pantry.parsers').setup()")

    t.matches("nvim%-treesitter is missing", message)
    eq({ true, true }, { p.is_enabled(), p.highlighted(p.open("c")) })
  end)
end)
