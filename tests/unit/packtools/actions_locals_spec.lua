local t = require("test.testutil")
local make_sut = require("tests.helpers.packtools_actions").make_sut

t.describe("packtools local copy actions", function()
  t.it("remembers a local folder for a plugin and gives it in the row", function()
    local actions, _, state = make_sut({ locals = { flash = "/code/flash" } })

    local rows = actions.use_local("oil.nvim", "/code/oil")

    t.eq({ "/code/oil", { flash = "/code/flash", ["oil.nvim"] = "/code/oil" } }, { rows[1]["local"], state.locals })
  end)

  t.it("forgets a plugin's local folder so it loads from vim.pack again", function()
    local actions, _, state = make_sut({ locals = { flash = "/code/flash", ["oil.nvim"] = "/code/oil" } })

    actions.use_remote("oil.nvim")

    t.eq({ flash = "/code/flash" }, state.locals)
  end)

  t.it("says a switch takes effect when Neovim restarts, as information", function()
    local actions = make_sut({})
    local later = { message = "takes effect when Neovim restarts", info = true }

    t.eq({
      { vim.tbl_extend("force", { plugin = "oil.nvim", ["local"] = "/code/oil" }, later) },
      { vim.tbl_extend("force", { plugin = "oil.nvim" }, later) },
    }, { actions.use_local("oil.nvim", "/code/oil"), actions.use_remote("oil.nvim") })
  end)

  t.it("lists a plugin loading from its chosen local folder with that folder", function()
    local actions = make_sut({
      entries = { { name = "oil.nvim", dir = "/code/oil", when = "startup" } },
      locals = { ["oil.nvim"] = "/code/oil" },
    })

    t.eq("/code/oil", actions.list()[1]["local"])
  end)

  t.it("says in health that a plugin loads from its chosen local folder", function()
    local actions = make_sut({
      entries = { { name = "oil.nvim", dir = "/code/oil", when = "startup" } },
      locals = { ["oil.nvim"] = "/code/oil" },
      folders = { "/code/oil" },
    })

    t.eq({
      { plugin = "oil.nvim", field = "local", message = "loads from /code/oil", info = true, ["local"] = "/code/oil" },
    }, actions.health())
  end)
end)
