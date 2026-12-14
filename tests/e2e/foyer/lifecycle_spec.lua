local t = require("test.testutil")
local Jar = require("pantry.foyer.jar")
local Highlights = require("pantry.foyer.highlights")
local eq = t.eq

t.describe("foyer lifecycle", function()
  local shown, sut

  t.before_each(function()
    shown = nil
    sut = Jar.new({
      show = function(config)
        shown = config
      end,
      close = function() end,
    }, {}, Highlights.new())
  end)
  t.after_each(function()
    sut.disable()
    vim.cmd("highlight clear")
  end)

  local config_after = function(...)
    for _, opts in ipairs({ ... }) do
      sut.setup(opts)
    end
    sut.open()
    return shown
  end

  t.it("each setup starts again from the defaults", function()
    local config = config_after({ tasks = false, width = 50 }, { tasks = { limit = 1 } })
    eq({ { source = "TASKS.md", limit = 1, title = "Tasks" }, 74 }, { config.tasks, config.width })
  end)

  local installed = function()
    return {
      sut.is_enabled(),
      vim.fn.exists(":Foyer") == 2,
      vim.api.nvim_get_hl(0, { name = "PantryFoyerContext" }).link,
    }
  end

  t.it("disable undoes everything setup installed, and is_enabled reports it", function()
    sut.setup({})
    eq({ true, true, "Comment" }, installed())

    sut.disable()
    vim.api.nvim_exec_autocmds("VimEnter", { modeline = false })
    vim.api.nvim_exec_autocmds("ColorScheme", { modeline = false })

    eq({ false, false }, installed())
    eq(nil, shown)
  end)

  t.it("setup with enabled = false undoes the setup before it", function()
    sut.setup({})
    sut.setup({ enabled = false })
    eq({ false, false }, installed())
  end)

  t.it("disable forgets the options of the setup before it", function()
    sut.setup({ width = 50 })

    sut.disable()
    sut.open()

    eq(74, shown.width)
  end)

  t.it("setup leaves a command that already owns the Foyer name in place", function()
    local called = false
    vim.api.nvim_create_user_command("Foyer", function()
      called = true
    end, {})

    sut.setup({ autoopen = false })
    vim.cmd.Foyer()
    sut.disable()

    local survives = vim.fn.exists(":Foyer")
    if survives == 2 then
      vim.api.nvim_del_user_command("Foyer")
    end
    eq({ true, 2 }, { called, survives })
  end)

  t.it("setup and disable keep a color that the user set", function()
    vim.api.nvim_set_hl(0, "PantryFoyerContext", { fg = "#ff0000" })

    sut.setup({})
    local after_setup = vim.api.nvim_get_hl(0, { name = "PantryFoyerContext" })
    sut.disable()

    eq(
      { { fg = 0xff0000 }, { fg = 0xff0000 } },
      { after_setup, vim.api.nvim_get_hl(0, { name = "PantryFoyerContext" }) }
    )
  end)

  local problem = function(opts)
    local ok, message = pcall(sut.setup, opts)
    return not ok and message:match("pantry%.foyer%.[%w%.]+") or nil
  end

  t.it("a bad option stops setup with a message naming it, and installs nothing", function()
    eq("pantry.foyer.width", problem({ width = "wide" }))
    eq("pantry.foyer.width", problem({ width = 0 }))
    eq("pantry.foyer.limit", problem({ limit = false }))
    eq("pantry.foyer.hint", problem({ hint = "yes" }))
    eq("pantry.foyer.icon", problem({ icon = "λ" }))
    eq("pantry.foyer.tasks", problem({ tasks = true }))
    eq("pantry.foyer.tasks.limit", problem({ tasks = { limit = -1 } }))
    eq("pantry.foyer.tasks.limit", problem({ tasks = { limit = 1.5 } }))
    eq("pantry.foyer.tasks.source", problem({ tasks = { source = { "chores", 3 } } }))
    eq("pantry.foyer.tasks.map", problem({ tasks = { map = "json" } }))
    eq("pantry.foyer.tasks.command", problem({ tasks = { command = { "chores" } } }))
    eq("pantry.foyer.tasks.file", problem({ tasks = { file = "TODO.md" } }))
    eq("pantry.foyer.pins.r", problem({ pins = { r = true } }))
    eq("pantry.foyer.pins.q", problem({ pins = { q = "quit.md" } }))
    eq("pantry.foyer.actions", problem({ actions = false }))
    eq("pantry.foyer.actions.f.desc", problem({ actions = { f = { action = vim.cmd.enew } } }))
    eq("pantry.foyer.actions.1", problem({ actions = { ["1"] = { desc = "one", action = vim.cmd.enew } } }))
    eq("pantry.foyer.actions.r", problem({ actions = { r = { desc = "read", action = vim.cmd.enew } } }))
    eq({ false, false }, installed())
  end)

  t.it("options that are not a table stop setup with a message naming the jar", function()
    local message = t.pcall_err(sut.setup, "wide")

    t.matches("pantry%.foyer: expected table, got string", message)
  end)

  t.it("a bad option leaves the setup before it in place", function()
    sut.setup({})
    problem({ width = "wide" })
    eq({ true, true, "Comment" }, installed())
  end)

  t.it("setup(false) is invalid and leaves the active setup in place", function()
    sut.setup({ width = 41 })

    local message = t.pcall_err(sut.setup, false)
    sut.open()

    t.matches("pantry%.foyer: expected table, got boolean", message)
    eq(41, shown.width)
  end)

  t.it("setup and disable leave other autocmd groups intact", function()
    local called = 0
    for _, name in ipairs({ "pantry.foyer", "pantry.foyer.highlights" }) do
      local group = vim.api.nvim_create_augroup(name, {})
      t.finally(function()
        pcall(vim.api.nvim_del_augroup_by_id, group)
      end)
      vim.api.nvim_create_autocmd("User", {
        group = group,
        pattern = "PantryFixture",
        callback = function()
          called = called + 1
        end,
      })
    end

    sut.setup({ autoopen = false })
    sut.disable()
    vim.api.nvim_exec_autocmds("User", { pattern = "PantryFixture" })

    eq(2, called)
  end)
end)
