local t = require("test.testutil")
local make_sut = require("tests.helpers.packtools_actions").make_sut

t.describe("packtools try actions", function()
  t.it("clones a plugin for this Neovim, puts it on the path and remembers it", function()
    local actions, pack, state = make_sut({})

    local rows = actions.try("stevearc/oil.nvim")

    t.eq({
      { { plugin = "oil.nvim", path = "/try/oil.nvim", message = "loaded for this Neovim only", info = true } },
      { "/try/oil.nvim" },
      { ["oil.nvim"] = { src = "https://github.com/stevearc/oil.nvim" } },
    }, { rows, pack.on_path, state.tried })
  end)

  t.it("keeps a tried plugin past the next start and gives the entry to paste", function()
    local actions, _, state = make_sut({ tried = { ["oil.nvim"] = { src = "https://github.com/stevearc/oil.nvim" } } })

    t.eq({
      { { plugin = "oil.nvim", entry = '{ src = "https://github.com/stevearc/oil.nvim" }' } },
      { ["oil.nvim"] = { src = "https://github.com/stevearc/oil.nvim", kept = true } },
    }, { actions.keep("oil.nvim"), state.tried })
  end)

  t.it("gives a problem row when asked to keep a plugin it did not try", function()
    t.eq({ { plugin = "oil.nvim", message = "was not tried" } }, make_sut({}).keep("oil.nvim"))
  end)

  t.it("gives the clean run's command and opens it in a terminal only where a screen shows", function()
    local shown, pack = make_sut({ screen = true })
    local headless, quiet = make_sut({})

    local opened = shown.try_clean("stevearc/oil.nvim")[1]
    local printed = headless.try_clean("stevearc/oil.nvim")[1]

    t.eq({ true, nil, 1, nil }, { opened.opened, printed.opened, #pack.terminals, quiet.terminals })
    t.matches("^env 'XDG_CACHE_HOME=/tmp/t/cache' .* '%-%-clean'", printed.command)
  end)

  t.it("removes the clean run's temp folder once its terminal closes, not before", function()
    local actions, pack = make_sut({ screen = true })
    actions.try_clean("stevearc/oil.nvim")
    local before = pack.removed

    pack.close_terminal()

    t.eq({ nil, { "/tmp/t" } }, { before, pack.removed })
  end)
end)
