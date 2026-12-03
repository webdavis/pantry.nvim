local t = require("test.testutil")
local Helpers = require("tests.helpers")
local p = require("tests.helpers.parsers")
local n = Helpers.n
local eq = t.eq

t.describe("parsers setup", function()
  Helpers.new_child()

  t.it("setup starts the requested batch install", function()
    p.hold_timers()

    p.setup({ ensure_installed = { "bash", "go" } }, { "python" }, { "bash" })

    eq({ { "bash", "go" } }, p.installs())
    eq({ { 1, "installing parsers 1 of 2", "running" } }, p.progress())
  end)

  t.it("FileType turns on highlighting and indent for a loadable parser", function()
    p.setup()

    local buf = p.open("c", "int main(void) {}")

    eq(true, p.highlighted(buf))
    eq("v:lua.require'nvim-treesitter'.indentexpr()", n.api.nvim_get_option_value("indentexpr", { buf = buf }))
  end)

  t.it("FileType enables folds only in windows showing the attached buffer", function()
    p.setup()
    local other = n.api.nvim_get_current_win()
    n.command("new")

    n.api.nvim_set_option_value("filetype", "c", { buf = 0 })

    eq("expr", n.api.nvim_get_option_value("foldmethod", { win = 0 }))
    eq("v:lua.vim.treesitter.foldexpr()", n.api.nvim_get_option_value("foldexpr", { win = 0 }))
    eq("manual", n.api.nvim_get_option_value("foldmethod", { win = other }))
  end)

  t.it("FileType leaves checkhealth indent alone", function()
    p.setup()

    local buf = p.open("checkhealth")

    eq("", n.api.nvim_get_option_value("indentexpr", { buf = buf }))
  end)

  t.it("setup installs a missing parser and turns on the buffers still waiting once it is built", function()
    p.hold_timers()
    p.unbuild("python")
    p.setup({}, { "python" })
    local kept = p.open("python", "def main(): pass")
    local deleted = p.open("python", "def main(): pass")
    local before_build = p.highlighted(kept)
    local installs, progress = p.installs(), p.progress()

    n.command("bdelete! " .. deleted)
    p.build()
    p.tick()

    eq(false, before_build)
    eq({ { "python" } }, installs)
    eq({ { 1, "installing python…", "running" } }, progress)
    eq({ true, false }, { p.highlighted(kept), p.highlighted(deleted) })
    eq({ 1, "python installed", "success" }, p.progress()[2])
  end)

  t.it("a buffer whose filetype changes while it waits is not started with the old parser", function()
    p.hold_timers()
    p.unbuild("python")
    p.setup({}, { "python" })
    local buf = p.open("python", "def main(): pass")

    n.api.nvim_set_option_value("filetype", "checkhealth", { buf = buf })
    p.build()
    p.tick()

    eq(false, p.highlighted(buf))
  end)

  t.it("setting up again leaves no buffer waiting on the earlier setup", function()
    p.hold_timers()
    p.unbuild("python")
    p.setup({}, { "python" })
    local buf = p.open("python", "def main(): pass")

    p.setup({ ignore = { python = true } }, { "python" })
    p.build()
    local had_pending_check = p.tick()

    eq(false, had_pending_check)
    eq(false, p.highlighted(buf))
  end)

  t.it("disable stops attaching parsers and is_enabled reports it", function()
    p.setup({}, {})
    local before = p.is_enabled()

    n.exec_lua("require('pantry.parsers').disable()")
    local buf = p.open("c", "int main(void) {}")

    eq({ true, false, false }, { before, p.is_enabled(), p.highlighted(buf) })
  end)

  t.it("disable restores the editor state of an attached buffer", function()
    p.setup()
    local buf = n.api.nvim_get_current_buf()
    n.command("filetype indent off")
    n.command("setlocal indentexpr=7 foldmethod=marker foldexpr=1")
    n.api.nvim_buf_set_lines(buf, 0, -1, false, { "int main(void) {}" })
    n.api.nvim_set_option_value("filetype", "c", { buf = buf })
    local highlighted = p.highlighted(buf)

    n.exec_lua("require('pantry.parsers').disable()")

    eq(true, highlighted)
    eq(false, p.highlighted(buf))
    eq("7", n.api.nvim_get_option_value("indentexpr", { buf = buf }))
    eq("marker", n.api.nvim_get_option_value("foldmethod", { win = 0 }))
    eq("1", n.api.nvim_get_option_value("foldexpr", { win = 0 }))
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

  t.it("setup rejects false without replacing the earlier setup", function()
    p.setup({ ignore = { c = true } })

    local message = t.pcall_err(n.exec_lua, "require('pantry.parsers').setup(false)")
    local buf = p.open("c", "int main(void) {}")

    t.matches("pantry%.parsers: expected table", message)
    eq(true, p.is_enabled())
    eq(false, p.highlighted(buf))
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
    local buf = p.open("c", "int main(void) {}")

    t.matches("nvim%-treesitter is missing", message)
    eq({ true, true }, { p.is_enabled(), p.highlighted(buf) })
  end)
end)
