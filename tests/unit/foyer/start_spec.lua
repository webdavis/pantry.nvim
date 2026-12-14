local t = require("test.testutil")
local eq = t.eq

t.describe("foyer start", function()
  local is_bare = function(state)
    local bare = { arguments = 0, name = "", lines = { "" }, stdin = false, reason = "normal", argv = { "nvim" } }
    return require("pantry.foyer.start").is_bare(vim.tbl_extend("force", bare, state))
  end

  t.it("a start with nothing to edit is bare", function()
    eq(true, is_bare({}))
  end)

  t.it("a start with file arguments is not bare", function()
    eq(false, is_bare({ arguments = 1 }))
  end)

  t.it("a start in a named buffer is not bare", function()
    eq(false, is_bare({ name = "/tmp/note.txt" }))
  end)

  t.it("a start in a buffer with text is not bare", function()
    eq(false, is_bare({ lines = { "text" } }))
    eq(false, is_bare({ lines = { "", "" } }))
  end)

  t.it("a start with piped input is not bare", function()
    eq(false, is_bare({ stdin = true }))
  end)

  t.it("a start by :restart is not bare, because the session comes back", function()
    eq(false, is_bare({ reason = "restart" }))
    eq(true, is_bare({ reason = "restart!" }))
  end)

  t.it("a start with a command to run is not bare, but one with only settings before the config is", function()
    local starts = {
      { "nvim", "+set ft=lua" },
      { "nvim", "-c", "Git log" },
      { "nvim", "-S" },
      { "nvim", "--cmd", "set noswapfile" },
      { "nvim", "-u", "+init.lua", "--listen", "/tmp/nvim.sock" },
      { "nvim", "--", "+notes.txt" },
    }

    local bare = vim.tbl_map(function(argv)
      return is_bare({ argv = argv })
    end, starts)

    eq({ false, false, false, true, true, true }, bare)
  end)

  local step = function(state)
    local base = {
      has_choice = true,
      same_buffer = true,
      unchanged = true,
      is_late = false,
      mode = "n",
      is_pending = false,
      at_start = false,
    }
    return require("pantry.foyer.start").step(vim.tbl_extend("force", base, state))
  end

  t.it("a screen with something to choose opens while the user stays where they were", function()
    eq({ "open", "drop", "drop" }, { step({}), step({ same_buffer = false }), step({ unchanged = false }) })
  end)

  t.it("a screen that opens late opens only in normal mode", function()
    eq(
      { "open", "drop", "open" },
      { step({ is_late = true }), step({ is_late = true, mode = "i" }), step({ mode = "i" }) }
    )
  end)

  t.it("with nothing to choose, the screen waits for what is pending, then says so, but not at start", function()
    eq({ "wait", "say", "drop" }, {
      step({ has_choice = false, is_pending = true }),
      step({ has_choice = false }),
      step({ has_choice = false, at_start = true }),
    })
  end)
end)
