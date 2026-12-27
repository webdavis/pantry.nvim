local t = require("test.testutil")

local helptools = require("pantry.helptools")
local unpin_windows = require("tests.helpers.unpin_windows")

local heading = function(text, tag)
  return text .. (" "):rep(78 - #text - #tag) .. tag
end

local pane_text = function(pane)
  return vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(pane), 0, -1, false)
end

local row_of = function(pane, text)
  for i, line in ipairs(pane_text(pane)) do
    if line:find(text, 1, true) then
      return i, line
    end
  end
end

t.describe("helptools sidebar window", function()
  local saved, home, page

  t.before_each(function()
    saved, home = vim.env.XDG_STATE_HOME, vim.fn.tempname()
    vim.env.XDG_STATE_HOME = home
    local doc = vim.fs.joinpath(home, "rtp", "doc")
    vim.fn.mkdir(doc, "p")
    vim.fn.writefile({
      "*demo.txt*  A demo page",
      ("="):rep(78),
      heading("Commands", "*demo-commands*"),
      "",
      ":Demo",
      ("="):rep(78),
      heading("Settings", "*demo-settings*"),
      "",
      "float.border = 'rounded'",
      "float.padding = 2",
      "keymaps = {}",
      "See |demo-commands| for more.",
    }, vim.fs.joinpath(doc, "demo.txt"))
    vim.cmd.helptags(doc)
    vim.opt.runtimepath:append(vim.fs.joinpath(home, "rtp"))
    vim.cmd("help demo.txt | only")
    page = vim.api.nvim_get_current_win()
  end)

  t.after_each(function()
    unpin_windows()
    vim.cmd("silent! helpclose | silent! only")
    vim.env.XDG_STATE_HOME = saved
    vim.fn.delete(home, "rf")
  end)

  t.it("opens beside the page, marking the group that holds the cursor", function()
    vim.api.nvim_win_set_cursor(page, { 10, 0 })
    local pane = helptools.sidebar()

    t.eq(
      { page, true },
      { vim.api.nvim_get_current_win(), vim.startswith(select(2, row_of(pane, "└╴float")), "▌") }
    )
  end)

  t.it("follows the cursor as it moves through the page", function()
    local pane = helptools.sidebar()
    vim.api.nvim_win_set_cursor(page, { 4, 0 })
    vim.api.nvim_exec_autocmds("CursorMoved", {})

    t.eq(true, vim.startswith(select(2, row_of(pane, "▾ Commands")), "▌"))
  end)

  t.it("jumps to an outline row with enter, and ctrl-o goes back", function()
    vim.api.nvim_win_set_cursor(page, { 4, 0 })
    local pane = helptools.sidebar()
    vim.api.nvim_set_current_win(pane)
    vim.api.nvim_win_set_cursor(pane, { row_of(pane, "Settings"), 0 })
    vim.api.nvim_feedkeys(vim.keycode("<CR>"), "x", false)
    local jumped = { vim.api.nvim_get_current_win(), vim.api.nvim_win_get_cursor(page)[1] }
    vim.api.nvim_feedkeys(vim.keycode("<C-o>"), "x", false)

    t.eq({ page, 7, 4 }, { jumped[1], jumped[2], vim.api.nvim_win_get_cursor(page)[1] })
  end)

  t.it("keeps the line above a group in view when it jumps there, where its parent is written", function()
    local pane = helptools.sidebar()
    vim.api.nvim_win_set_cursor(page, { 10, 0 })
    vim.api.nvim_exec_autocmds("CursorMoved", {})
    vim.api.nvim_win_set_cursor(page, { 1, 0 })
    vim.api.nvim_set_current_win(pane)
    vim.api.nvim_win_set_cursor(pane, { row_of(pane, "Settings"), 0 })
    vim.api.nvim_feedkeys(vim.keycode("<CR>"), "x", false)
    vim.api.nvim_set_current_win(pane)
    vim.api.nvim_win_set_cursor(pane, { row_of(pane, "float"), 0 })
    vim.api.nvim_feedkeys(vim.keycode("<CR>"), "x", false)

    t.eq({ 9, 8 }, { vim.api.nvim_win_get_cursor(page)[1], vim.fn.line("w0", page) })
  end)

  t.it("pins the section under the cursor with p, and opens a pin with enter", function()
    vim.api.nvim_win_set_cursor(page, { 9, 0 })
    local pane = helptools.sidebar()
    vim.api.nvim_set_current_win(pane)
    vim.api.nvim_feedkeys("p", "x", false)
    vim.api.nvim_win_set_cursor(page, { 1, 0 })
    vim.api.nvim_win_set_cursor(pane, { row_of(pane, "demo-settings"), 0 })
    vim.api.nvim_feedkeys(vim.keycode("<CR>"), "x", false)

    t.eq({ { "demo-settings" }, 7 }, { helptools.store().pins(), vim.api.nvim_win_get_cursor(page)[1] })
  end)

  t.it("names the page a pin belongs to", function()
    helptools.store().pin("demo-settings")
    local pane = helptools.sidebar()

    t.eq(true, vim.endswith(vim.trim(select(2, row_of(pane, "demo-settings"))), "demo"))
  end)

  t.it("unpins the pin on the row with x", function()
    helptools.store().pin("demo-settings")
    local pane = helptools.sidebar()
    vim.api.nvim_set_current_win(pane)
    vim.api.nvim_win_set_cursor(pane, { row_of(pane, "demo-settings"), 0 })
    vim.api.nvim_feedkeys("x", "x", false)

    t.eq({ {}, "  no pins" }, { helptools.store().pins(), pane_text(pane)[4] })
  end)

  t.it("leaves the page most of a narrow screen", function()
    local columns = vim.o.columns
    vim.o.columns = 60
    local pane = helptools.sidebar()
    local width = vim.api.nvim_win_get_width(pane)
    vim.o.columns = columns

    t.eq(24, width)
  end)

  t.it("shows the short legend at its foot, and every key after g?", function()
    local pane = helptools.sidebar()
    local short = pane_text(pane)[#pane_text(pane)]
    vim.api.nvim_set_current_win(pane)
    vim.api.nvim_feedkeys("g?", "x", false)

    t.eq({ true, true }, { short:find("g? all keys", 1, true) ~= nil, row_of(pane, "p pin") ~= nil })
  end)

  t.it("peeks at a link with K, opens it with enter, and ctrl-t comes back", function()
    helptools.sidebar()
    vim.api.nvim_win_set_cursor(page, { 12, 6 })
    vim.api.nvim_feedkeys("K", "x", false)
    local float = vim.iter(vim.api.nvim_tabpage_list_wins(0)):find(function(win)
      return vim.api.nvim_win_get_config(win).relative ~= ""
    end)
    local first = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(float), 0, 1, false)[1]
    vim.api.nvim_feedkeys("K", "x", false)
    vim.api.nvim_feedkeys(vim.keycode("<CR>"), "x", false)
    local opened =
      { vim.api.nvim_get_current_win(), vim.api.nvim_win_get_cursor(page)[1], vim.api.nvim_win_is_valid(float) }
    vim.api.nvim_feedkeys(vim.keycode("<C-t>"), "x", false)

    t.eq({ true, page, 3, false, 12 }, {
      vim.startswith(first, "Commands"),
      opened[1],
      opened[2],
      opened[3],
      vim.api.nvim_win_get_cursor(page)[1],
    })
  end)

  t.it("closes the peek when the cursor moves on", function()
    helptools.sidebar()
    vim.api.nvim_win_set_cursor(page, { 12, 6 })
    vim.api.nvim_feedkeys("K", "x", false)
    local wins = #vim.api.nvim_tabpage_list_wins(0)
    vim.api.nvim_feedkeys("k", "x", false)
    vim.api.nvim_exec_autocmds("CursorMoved", { buffer = 0 })

    t.eq({ 3, 2 }, { wins, #vim.api.nvim_tabpage_list_wins(0) })
  end)

  t.it("keeps the page's own K off a link, and gives it back when the sidebar closes", function()
    vim.keymap.set("n", "K", function()
      vim.g.own_k = (vim.g.own_k or 0) + 1
    end, { buffer = 0, desc = "own K" })
    local pane = helptools.sidebar()
    vim.api.nvim_win_set_cursor(page, { 1, 0 })
    vim.api.nvim_feedkeys("K", "x", false)
    vim.api.nvim_win_close(pane, true)
    vim.wait(100, function()
      return vim.fn.maparg("K", "n", false, true).desc == "own K"
    end)

    t.eq({ 1, "own K" }, { vim.g.own_k, vim.fn.maparg("K", "n", false, true).desc })
    vim.g.own_k = nil
  end)

  t.it("takes its K off the page when the sidebar closes", function()
    local pane = helptools.sidebar()
    vim.api.nvim_win_close(pane, true)
    vim.wait(100, function()
      return vim.fn.maparg("K", "n") == ""
    end)

    t.eq("", vim.fn.maparg("K", "n"))
  end)

  t.it("closes with the page", function()
    local pane = helptools.sidebar()
    vim.cmd("botright new")
    vim.api.nvim_win_close(page, true)
    vim.wait(100, function()
      return not vim.api.nvim_win_is_valid(pane)
    end)

    t.eq(false, vim.api.nvim_win_is_valid(pane))
  end)
end)
