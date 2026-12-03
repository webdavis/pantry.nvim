local t = require("test.testutil")
local eq = t.eq

local real_screen = require("pantry.foyer.screen")

local shown

t.describe("foyer lifecycle", function()
  t.before_each(function()
    shown = nil
    package.loaded["pantry.foyer.screen"] = {
      show = function(config)
        shown = config
      end,
    }
    package.loaded["pantry.foyer"] = nil
  end)
  t.after_each(function()
    pcall(require("pantry.foyer").disable)
    package.loaded["pantry.foyer.screen"] = real_screen
    package.loaded["pantry.foyer"] = nil
    vim.cmd("highlight clear")
  end)

  local foyer = function()
    return require("pantry.foyer")
  end

  local config_after = function(...)
    for _, opts in ipairs({ ... }) do
      foyer().setup(opts)
    end
    foyer().open()
    return shown
  end

  t.it("each setup starts again from the defaults", function()
    local config = config_after({ tasks = false, width = 50 }, { tasks = { count = 1 } })
    eq({ { source = "TASKS.md", count = 1, title = "Tasks" }, 74 }, { config.tasks, config.width })
  end)

  local installed = function()
    return {
      foyer().is_enabled(),
      vim.fn.exists(":Foyer") == 2,
      pcall(vim.api.nvim_get_autocmds, { group = "pantry.foyer.highlights" }),
      vim.api.nvim_get_hl(0, { name = "PantryFoyerKey" }).link,
    }
  end

  t.it("disable undoes everything setup installed, and is_enabled reports it", function()
    foyer().setup({})
    eq({ true, true, true, "Pmenu" }, installed())
    eq(2, #vim.api.nvim_get_autocmds({ group = "pantry.foyer" }))
    foyer().disable()
    eq({ false, false, false, nil }, installed())
    eq(false, pcall(vim.api.nvim_get_autocmds, { group = "pantry.foyer" }))
  end)

  t.it("setup with enabled = false undoes the setup before it", function()
    foyer().setup({})
    foyer().setup({ enabled = false })
    eq({ false, false, false, nil }, installed())
  end)

  t.it("setup and disable keep a color that the user set", function()
    vim.api.nvim_set_hl(0, "PantryFoyerKey", { fg = "#ff0000" })

    foyer().setup({})
    local after_setup = vim.api.nvim_get_hl(0, { name = "PantryFoyerKey" })
    foyer().disable()

    eq({ { fg = 0xff0000 }, { fg = 0xff0000 } }, { after_setup, vim.api.nvim_get_hl(0, { name = "PantryFoyerKey" }) })
  end)

  local problem = function(opts)
    local ok, message = pcall(foyer().setup, opts)
    return not ok and message:match("pantry%.foyer%.[%w%.]+") or nil
  end

  t.it("a bad option stops setup with a message naming it, and installs nothing", function()
    eq("pantry.foyer.width", problem({ width = "wide" }))
    eq("pantry.foyer.width", problem({ width = 0 }))
    eq("pantry.foyer.limit", problem({ limit = false }))
    eq("pantry.foyer.hint", problem({ hint = "yes" }))
    eq("pantry.foyer.icon", problem({ icon = "λ" }))
    eq("pantry.foyer.tasks", problem({ tasks = true }))
    eq("pantry.foyer.tasks.count", problem({ tasks = { count = -1 } }))
    eq("pantry.foyer.tasks.count", problem({ tasks = { count = 1.5 } }))
    eq("pantry.foyer.tasks.source", problem({ tasks = { source = { "chores", 3 } } }))
    eq("pantry.foyer.tasks.map", problem({ tasks = { map = "json" } }))
    eq("pantry.foyer.tasks.command", problem({ tasks = { command = { "chores" } } }))
    eq("pantry.foyer.tasks.file", problem({ tasks = { file = "TODO.md" } }))
    eq("pantry.foyer.pins.r", problem({ pins = { r = true } }))
    eq("pantry.foyer.pins.q", problem({ pins = { q = "quit.md" } }))
    eq("pantry.foyer.actions", problem({ actions = false }))
    eq("pantry.foyer.actions.f.label", problem({ actions = { f = { run = vim.cmd.enew } } }))
    eq("pantry.foyer.actions.1", problem({ actions = { ["1"] = { label = "one", run = vim.cmd.enew } } }))
    eq("pantry.foyer.actions.r", problem({ actions = { r = { label = "read", run = vim.cmd.enew } } }))
    eq({ false, false, false, nil }, installed())
  end)

  t.it("a bad option leaves the setup before it in place", function()
    foyer().setup({})
    problem({ width = "wide" })
    eq({ true, true, true, "Pmenu" }, installed())
  end)
end)
