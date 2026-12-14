local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

t.describe("search setup", function()
  Helpers.new_child()

  local link = function(name)
    return n.api.nvim_get_hl(0, { name = name }).link
  end

  t.it("setup() links the highlight groups and a colorscheme can set its own", function()
    n.exec_lua([[vim.api.nvim_set_hl(0, "PantrySearchHint", { fg = "#ff0000" })]])
    n.exec_lua([[require("pantry").setup({ search = {} })]])
    eq(0xff0000, n.api.nvim_get_hl(0, { name = "PantrySearchHint" }).fg)
    local links = {
      PantrySearchPosition = "DiagnosticVirtualTextInfo",
      PantrySearchFold = "DiagnosticVirtualTextInfo",
      PantrySearchBadge = "CurSearch",
      PantrySearchNumber = "LineNr",
      PantrySearchScrollbarTrack = "PmenuSbar",
      PantrySearchScrollbarThumb = "PmenuThumb",
      PantrySearchScrollbar = "Search",
      PantrySearchScrollbarCurrent = "CurSearch",
      PantrySearchWrap = "IncSearch",
      PantrySearchListMatch = "CurSearch",
      PantrySearchListLine = "LineNr",
      PantrySearchListFile = "Directory",
      PantrySearchListTitle = "Title",
    }
    for name, target in pairs(links) do
      eq({ name, target }, { name, link(name) })
    end
    n.command("highlight clear")
    n.command("doautocmd ColorScheme")
    eq("NonText", link("PantrySearchHint"))
  end)

  t.it("disable() removes the links it set and leaves groups the user set", function()
    n.exec_lua([[require("pantry.search").setup({})]])
    n.command("highlight PantrySearchHint guifg=#ff0000 | highlight! link PantrySearchFold Title")

    n.exec_lua([[require("pantry.search").disable()]])

    eq({ nil, nil, 0xff0000, "Title" }, {
      link("PantrySearchPosition"),
      link("PantrySearchListMatch"),
      n.api.nvim_get_hl(0, { name = "PantrySearchHint" }).fg,
      link("PantrySearchFold"),
    })
  end)

  t.it("the search command line stays as Neovim has it unless complete is on", function()
    n.exec_lua([[require("pantry.search").setup({})]])
    eq(0, n.fn.exists("#pantry.search.complete#CmdlineChanged"))
    n.exec_lua([[require("pantry.search").setup({ complete = true })]])
    eq(1, n.fn.exists("#pantry.search.complete#CmdlineChanged"))
  end)

  local installed = function()
    local count = function(group)
      return n.fn.exists("#" .. group) == 1 and #n.api.nvim_get_autocmds({ group = group }) or 0
    end
    local floats = vim.tbl_filter(function(win)
      return n.api.nvim_win_get_config(win).relative ~= ""
    end, n.api.nvim_list_wins())
    return {
      count("pantry.search"),
      count("pantry.search.cache"),
      count("pantry.search.complete"),
      count("pantry.search.highlights"),
      #floats,
      n.exec_lua([[return require("pantry.search").is_enabled()]]),
    }
  end

  t.it("setup() twice installs one set, and disable() removes it all", function()
    local setup = function()
      n.exec_lua([[require("pantry.search").setup({ scrollbar = { min_width = 0, min_height = 0 } })]])
      n.command("redraw")
    end
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "foo", "x", "foo" })
    Helpers.type_keys("/foo<CR>")
    setup()
    local once = installed()

    setup()
    local twice = installed()
    n.exec_lua([[require("pantry.search").disable()]])
    n.command("redraw")
    local disabled = installed()

    eq(1, once[5])
    eq(true, once[6])
    eq(once, twice)
    eq({ 0, 0, 0, 0, 0, false }, disabled)
  end)

  t.it("disable() takes the match numbers out of the text", function()
    n.exec_lua([[require("pantry.search").setup({ numbers = true })]])
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "foo", "foo" })
    Helpers.type_keys("/foo<CR>")
    n.command("redraw")
    local marks = function()
      local ns = n.api.nvim_get_namespaces()["pantry.search.numbers"]
      return #n.api.nvim_buf_get_extmarks(0, ns, 0, -1, {})
    end
    local numbered = marks()

    n.exec_lua([[require("pantry.search").disable()]])

    eq({ 2, 0 }, { numbered, marks() })
  end)

  t.it("disable() closes the match list and leaves the user's quickfix window open", function()
    n.exec_lua([[require("pantry.search").setup({})]])
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "foo", "foo" })
    Helpers.type_keys("/foo<CR>")
    n.command("copen | wincmd p")
    n.exec_lua([[require("pantry.search").list()]])
    local filetypes = function()
      return vim.tbl_map(function(win)
        return n.api.nvim_get_option_value("filetype", { buf = n.api.nvim_win_get_buf(win) })
      end, n.api.nvim_list_wins())
    end
    local opened = filetypes()

    n.exec_lua([[require("pantry.search").disable()]])

    eq({ "", "qf", "pantry-search" }, opened)
    eq({ "", "qf" }, filetypes())
    eq(0, #vim.tbl_filter(function(info)
      return n.api.nvim_get_option_value("filetype", { buf = info.bufnr }) == "pantry-search"
    end, n.fn.getbufinfo()))
  end)

  t.it("disable() leaves no autocommand group behind", function()
    n.exec_lua([[require("pantry.search").setup({ complete = true })]])

    n.exec_lua([[require("pantry.search").disable()]])

    local groups = vim.tbl_map(function(group)
      return n.fn.exists("#" .. group)
    end, { "pantry.search", "pantry.search.cache", "pantry.search.complete", "pantry.search.highlights" })
    eq({ 0, 0, 0, 0 }, groups)
  end)

  t.it("hides Neovim's own search count while the jar shows its count, until disable()", function()
    local shortmess = function()
      return n.api.nvim_get_option_value("shortmess", {})
    end
    n.api.nvim_set_option_value("shortmess", "ltToOCF", {})
    local before = shortmess()
    n.exec_lua([[require("pantry.search").setup({})]])
    local hidden = shortmess()
    n.exec_lua([[require("pantry.search").setup({ native_count = true })]])
    local kept = shortmess()

    n.exec_lua([[require("pantry.search").disable()]])

    eq({ before .. "S", before, before }, { hidden, kept, shortmess() })
  end)

  t.it("rejects false without replacing the live setup", function()
    n.exec_lua([[require("pantry.search").setup({ complete = false }); vim.o.wildmode = "full"]])

    local result = n.exec_lua([[
      local ok, err = pcall(require("pantry.search").setup, false)
      return { ok, err }
    ]])
    Helpers.type_keys("/")

    eq(false, result[1])
    t.matches("pantry%.search: expected table, got boolean", result[2])
    eq("full", n.api.nvim_get_option_value("wildmode", {}))
  end)

  t.it("disable() restores 'wildmode' while search completion is open", function()
    n.exec_lua([[vim.o.wildmode = "longest:full"; require("pantry.search").setup({ complete = true })]])
    Helpers.type_keys("/")
    eq("noselect,full", n.api.nvim_get_option_value("wildmode", {}))

    n.exec_lua([[require("pantry.search").disable()]])

    eq("longest:full", n.api.nvim_get_option_value("wildmode", {}))
  end)

  t.it("a search in a buffer over 5000 lines opens no suggestions", function()
    n.exec_lua([[vim.o.wildmode = "full"; require("pantry.search").setup({ complete = true })]])
    n.api.nvim_buf_set_lines(0, 0, -1, false, vim.split(("x\n"):rep(5000), "\n"))

    Helpers.type_keys("/")

    eq("full", n.api.nvim_get_option_value("wildmode", {}))
  end)

  t.it("does not raise 'maxsearchcount' after a status listener disables search", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, vim.split(("foo foo\n"):rep(600), "\n"))
    n.exec_lua([[
      local search = require("pantry.search")
      search.setup({ scrollbar = false })
      vim.api.nvim_create_autocmd("User", { pattern = "PantrySearch", once = true, callback = search.disable })
    ]])

    Helpers.type_keys("/foo<CR>")
    n.command("redraw")

    eq(999, n.api.nvim_get_option_value("maxsearchcount", {}))
  end)

  t.it("does not reopen the scrollbar after a count limit listener disables search", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, vim.split(("foo foo\n"):rep(600), "\n"))
    n.exec_lua([[
      local search = require("pantry.search")
      search.setup({ scrollbar = { min_width = 0, min_height = 0 } })
      vim.api.nvim_create_autocmd("OptionSet", {
        pattern = "maxsearchcount",
        once = true,
        callback = search.disable,
      })
    ]])

    Helpers.type_keys("/foo<CR>")
    n.command("redraw")

    eq(false, n.exec_lua([[return require("pantry.search").is_enabled()]]))
    eq(0, installed()[5])
  end)

  t.it("a replacement setup starts with the full search scope", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "local foo = 1", "-- foo" })
    n.exec_lua([[
      vim.treesitter.start(0, "lua")
      vim.notify = function() end
      local search = require("pantry.search")
      search.setup({ scrollbar = false })
      search.syntax("comments")
    ]])
    Helpers.type_keys("/foo<CR>")
    n.api.nvim_win_set_cursor(0, { 2, 3 })
    eq("1/1 comments", n.exec_lua([[return require("pantry.search").status()]]))

    n.exec_lua([[require("pantry.search").setup({ scrollbar = false })]])

    eq("2/2", n.exec_lua([[return require("pantry.search").status()]]))
  end)

  t.it("disable() forgets the active search scope", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "local foo = 1", "-- foo" })
    n.exec_lua([[
      vim.treesitter.start(0, "lua")
      vim.notify = function() end
      local search = require("pantry.search")
      search.setup({ scrollbar = false })
      search.syntax("comments")
    ]])
    Helpers.type_keys("/foo<CR>")
    n.api.nvim_win_set_cursor(0, { 2, 3 })
    eq("1/1 comments", n.exec_lua([[return require("pantry.search").status()]]))

    n.exec_lua([[
      local search = require("pantry.search")
      search.disable()
      search.setup({ scrollbar = false })
    ]])

    eq("2/2", n.exec_lua([[return require("pantry.search").status()]]))
  end)

  t.it("disable() puts 'maxsearchcount' back after a search raised it", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, vim.split(("foo foo\n"):rep(600), "\n"))
    n.exec_lua([[require("pantry.search").setup({ scrollbar = false })]])
    Helpers.type_keys("/foo<CR>")
    n.command("redraw")
    eq(1200, n.api.nvim_get_option_value("maxsearchcount", {}))

    n.exec_lua([[require("pantry.search").disable()]])

    eq(999, n.api.nvim_get_option_value("maxsearchcount", {}))
  end)
end)
