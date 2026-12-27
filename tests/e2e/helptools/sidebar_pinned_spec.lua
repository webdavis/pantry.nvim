local t = require("test.testutil")

local helptools = require("pantry.helptools")
local unpin_windows = require("tests.helpers.unpin_windows")

local pinnable = vim.fn.exists("+winpinned") == 1

local open_beside_help = function()
  vim.cmd("help help.txt | only")
  local page = vim.api.nvim_get_current_win()
  local pane = helptools.sidebar()
  vim.api.nvim_set_current_win(page)
  return pane
end

t.describe("helptools pinned sidebar", function()
  t.after_each(function()
    unpin_windows()
    vim.cmd("silent! tabonly | silent! only")
  end)

  t.it("survives :only run from the help page by default", function()
    t.skip(not pinnable, "the pinned sidebar needs Neovim 0.13 or newer")
    helptools.setup()
    local pane = open_beside_help()
    vim.cmd("only")

    t.eq(true, vim.api.nvim_win_is_valid(pane))
  end)

  t.it("closes with :only when pinned is off", function()
    helptools.setup({ sidebar = { pinned = false } })
    local pane = open_beside_help()
    vim.cmd("only")

    t.eq(false, vim.api.nvim_win_is_valid(pane))
  end)

  t.it("fails setup naming the option when pinned is not a boolean", function()
    t.matches(
      "pantry.helptools.sidebar.pinned: expected boolean",
      t.pcall_err(helptools.setup, { sidebar = { pinned = "yes" } }),
      true
    )
  end)

  t.it("closes with q though it is pinned", function()
    helptools.setup()
    local pane = open_beside_help()
    vim.api.nvim_set_current_win(pane)
    vim.api.nvim_feedkeys("q", "x", false)

    t.eq(false, vim.api.nvim_win_is_valid(pane))
  end)

  t.it("is pinned again when it opens after a close", function()
    t.skip(not pinnable, "the pinned sidebar needs Neovim 0.13 or newer")
    helptools.setup()
    vim.api.nvim_win_close(open_beside_help(), false)
    local page = vim.api.nvim_get_current_win()
    local pane = helptools.sidebar()
    vim.api.nvim_set_current_win(page)
    vim.cmd("only")

    t.eq(true, vim.api.nvim_win_is_valid(pane))
  end)

  t.it("opens with the default setup on a Neovim without 'winpinned'", function()
    t.skip(pinnable, "this Neovim has 'winpinned'")
    helptools.setup()
    local pane = open_beside_help()

    t.eq({ true, 2 }, { vim.api.nvim_win_is_valid(pane), #vim.api.nvim_tabpage_list_wins(0) })
  end)
end)
