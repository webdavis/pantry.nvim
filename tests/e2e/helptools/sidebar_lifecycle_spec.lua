local t = require("test.testutil")

local helptools = require("pantry.helptools")
local unpin_windows = require("tests.helpers.unpin_windows")

t.describe("helptools sidebar lifecycle", function()
  t.after_each(function()
    unpin_windows()
    vim.cmd("silent! tabonly | silent! only")
    pcall(vim.keymap.del, "n", "K")
  end)

  t.it("closes with a help page that sat in a tab of its own", function()
    vim.cmd("tab help help.txt")
    local pane = helptools.sidebar()
    vim.cmd("quit")
    vim.wait(100, function()
      return not vim.api.nvim_win_is_valid(pane)
    end)

    t.eq({ false, 1 }, { vim.api.nvim_win_is_valid(pane), #vim.api.nvim_list_tabpages() })
  end)

  t.it("keeps one sidebar per page and goes to it when asked again", function()
    vim.cmd("help help.txt | only")
    local first = helptools.sidebar()
    vim.cmd("wincmd p")
    local second = helptools.sidebar()

    t.eq({ first, first, 2 }, { second, vim.api.nvim_get_current_win(), #vim.api.nvim_tabpage_list_wins(0) })
  end)

  t.it("runs a global K off a link while the pane is open, and leaves it mapped after", function()
    vim.keymap.set("n", "K", function()
      vim.g.global_k = (vim.g.global_k or 0) + 1
    end, { desc = "global K" })
    vim.cmd("help help.txt | only")
    local pane = helptools.sidebar()
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    vim.api.nvim_feedkeys("K", "x", false)
    vim.api.nvim_win_close(pane, true)
    vim.wait(100, function()
      return vim.fn.maparg("K", "n", false, true).buffer == 0
    end)

    t.eq({ 1, "global K", 0 }, {
      vim.g.global_k,
      vim.fn.maparg("K", "n", false, true).desc,
      vim.fn.maparg("K", "n", false, true).buffer,
    })
    vim.g.global_k = nil
  end)
end)
