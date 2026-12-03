local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

t.describe("search api", function()
  Helpers.new_child([[require("pantry.search").setup({ map = false })]])

  local searched = function(lines, pattern)
    n.api.nvim_buf_set_lines(0, 0, -1, false, lines)
    n.fn.setreg("/", pattern)
    n.command("let v:hlsearch = 1")
  end

  local notices = function()
    return n.exec_lua("return _G.notices")
  end

  local code = function()
    n.exec_lua([[
    _G.notices = {}
    vim.notify = function(message)
      table.insert(_G.notices, message)
    end
  ]])
    searched({ "local foo = 1", "local function f()", "  return foo -- foo", "end" }, "foo")
    n.api.nvim_set_option_value("filetype", "lua", { buf = 0 })
    n.exec_lua([[vim.treesitter.start()]])
  end

  local search = function(call)
    return n.exec_lua("return " .. ("require('pantry.search').%s"):format(call))
  end

  t.it("status() gives the index and total for the current window", function()
    searched({ "foo", "x", "foo" }, "foo")
    n.api.nvim_win_set_cursor(0, { 3, 0 })
    eq("2/2", search("status()"))
    n.command("nohlsearch")
    eq("", search("status()"))
  end)

  t.it("status() is empty after disable()", function()
    searched({ "foo", "x", "foo" }, "foo")
    n.exec_lua([[require("pantry.search").disable()]])
    eq("", search("status()"))
  end)

  t.it("syntax() and here() set no scope after disable()", function()
    code()
    n.api.nvim_win_set_cursor(0, { 3, 2 })
    n.exec_lua([[require("pantry.search").disable()]])
    n.exec_lua([[require("pantry.search").syntax("comments")]])
    n.exec_lua([[require("pantry.search").here()]])
    n.exec_lua([[require("pantry.search").setup({ map = false })]])
    eq("1/3", search("status()"))
    eq({}, notices())
  end)

  t.it("syntax() sets or cycles the syntax scope and says which is on", function()
    code()
    eq("0/3", search("status()"))
    n.exec_lua([[require("pantry.search").syntax("comments")]])
    eq("0/1", search("status()"))
    n.exec_lua([[require("pantry.search").syntax()]])
    eq("", search("status()"))
    eq({ "Search scope: comments", "Search scope: strings" }, notices())
  end)

  t.it("syntax() rejects an unknown kind and keeps the scope it had", function()
    code()
    n.exec_lua([[require("pantry.search").syntax("comments")]])
    local ok, err = pcall(n.exec_lua, [[require("pantry.search").syntax("comment")]])
    eq({ false, true }, { ok, err:find("kind", 1, true) ~= nil })
    eq("0/1", search("status()"))
    n.exec_lua([[require("pantry.search").syntax()]])
    eq({ "Search scope: comments", "Search scope: strings" }, notices())
  end)

  t.it("here() limits the search to the block under the cursor and back", function()
    code()
    n.api.nvim_win_set_cursor(0, { 3, 2 })
    n.exec_lua([[require("pantry.search").here()]])
    eq("0/2", search("status()"))
    n.exec_lua([[require("pantry.search").here()]])
    eq("1/3", search("status()"))
    n.api.nvim_win_set_cursor(0, { 1, 0 })
    n.exec_lua([[require("pantry.search").here()]])
    eq({ "Search scope: lines 2 to 4", "Search scope: the whole buffer", "Search scope: the whole buffer" }, notices())
  end)

  t.it("a buffer that is deleted and opened again has the whole buffer as its scope", function()
    local path = n.fn.tempname() .. ".lua"
    n.fn.writefile({ "local function f()", "  return foo", "end", "print(foo)" }, path)
    n.command("edit " .. path)
    n.fn.setreg("/", "foo")
    n.api.nvim_win_set_cursor(0, { 2, 2 })
    n.exec_lua([[require("pantry.search").here()]])

    n.command("enew | bdelete # | buffer #")
    n.command("let v:hlsearch = 1")

    eq("0/2", search("status()"))
  end)

  t.it("a scope set to false cannot be turned on", function()
    n.exec_lua([[require("pantry.search").setup({ map = false, scope = { syntax = false } })]])
    code()
    n.api.nvim_win_set_cursor(0, { 3, 2 })
    n.exec_lua([[require("pantry.search").syntax("comments")]])
    eq("1/3", search("status()"))
    n.exec_lua([[require("pantry.search").setup({ map = false, scope = { here = false } })]])
    n.exec_lua([[require("pantry.search").here()]])
    eq("1/3", search("status()"))
    n.exec_lua([[require("pantry.search").setup({ map = false, scope = false })]])
    n.exec_lua([[require("pantry.search").here()]])
    n.exec_lua([[require("pantry.search").syntax("comments")]])
    eq("1/3", search("status()"))
    eq({}, notices())
  end)

  t.it("turning a scope control off removes the filter it set", function()
    code()
    n.api.nvim_win_set_cursor(0, { 3, 2 })
    n.exec_lua([[require("pantry.search").here()]])
    n.exec_lua([[require("pantry.search").syntax("code")]])
    eq("0/1", search("status()"))
    n.exec_lua([[require("pantry.search").setup({ map = false, scope = { syntax = false } })]])
    eq("0/2", search("status()"))
    n.exec_lua([[require("pantry.search").setup({ map = false, scope = { here = false } })]])
    eq("1/3", search("status()"))
  end)

  t.it("next() and prev() land only on matches inside the scope", function()
    code()
    n.exec_lua([[require("pantry.search").syntax("code")]])
    n.exec_lua([[require("pantry.search").next()]])
    eq({ 1, 6 }, n.api.nvim_win_get_cursor(0))
    n.exec_lua([[require("pantry.search").next()]])
    eq({ 3, 9 }, n.api.nvim_win_get_cursor(0))
    n.exec_lua([[require("pantry.search").next()]])
    eq({ 1, 6 }, n.api.nvim_win_get_cursor(0))
    n.exec_lua([[require("pantry.search").prev()]])
    eq({ 3, 9 }, n.api.nvim_win_get_cursor(0))
    eq({
      "Search hit the bottom and continued at the top",
      "Search hit the top and continued at the bottom",
    }, vim.list_slice(notices(), 2))
  end)

  t.it("quickfix() fills the quickfix list with the matches inside the scope", function()
    code()
    n.exec_lua([[require("pantry.search").syntax("code")]])
    n.exec_lua([[require("pantry.search").quickfix()]])
    local list = n.fn.getqflist({ title = 1, items = 1 })
    eq('matches for "foo" (2)', list.title)
    eq(
      { { 1, 7, "local foo = 1" }, { 3, 10, "  return foo -- foo" } },
      vim.tbl_map(function(item)
        return { item.lnum, item.col, item.text }
      end, list.items)
    )
    eq("quickfix", n.api.nvim_get_option_value("buftype", { buf = 0 }))
  end)

  t.it("go() jumps to the match with that number inside the scope, or to the nearest end", function()
    code()
    n.exec_lua([[require("pantry.search").go(2)]])
    eq({ 3, 9 }, n.api.nvim_win_get_cursor(0))
    n.exec_lua([[require("pantry.search").go(99)]])
    eq({ 3, 16 }, n.api.nvim_win_get_cursor(0))
    n.exec_lua([[require("pantry.search").syntax("code")]])
    n.exec_lua([[require("pantry.search").go(0)]])
    eq({ 1, 6 }, n.api.nvim_win_get_cursor(0))
    n.exec_lua([[require("pantry.search").go(3)]])
    eq({ 3, 9 }, n.api.nvim_win_get_cursor(0))
    eq({ "Search scope: code" }, notices())
  end)

  t.it("go() says so when there is no match to go to", function()
    code()
    n.fn.setreg("/", "nowhere")
    n.exec_lua([[require("pantry.search").go(1)]])
    n.fn.setreg("/", "")
    n.exec_lua([[require("pantry.search").go(1)]])
    eq({ [[No matches for "nowhere"]], "No search pattern yet" }, notices())
    eq({ 1, 0 }, n.api.nvim_win_get_cursor(0))
  end)

  t.it("toggle() accepts only the six display pieces", function()
    for _, piece in ipairs({ "complete", "scope", "hint" }) do
      local ok, err = pcall(n.exec_lua, ([[require("pantry.search").toggle(%q)]]):format(piece))
      eq({ false, true }, { ok, err:find("position", 1, true) ~= nil })
    end
    eq(false, pcall(n.exec_lua, [[require("pantry.search").toggle()]]))
    n.exec_lua([[require("pantry.search").toggle("hints")]])
  end)
end)
