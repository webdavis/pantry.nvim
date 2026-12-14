local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local screen = Helpers.screen()
local eq = t.eq

t.describe("search wiring", function()
  Helpers.new_child()

  local floats = function()
    n.command("redraw")
    return vim.tbl_filter(function(win)
      return n.api.nvim_win_get_config(win).relative ~= ""
    end, n.api.nvim_list_wins())
  end

  t.it("a typed search keeps the status, the scrollbar and the wrap notice up to date", function()
    n.exec_lua([[
    _G.statuses, _G.notices = {}, {}
    vim.notify = function(message)
      table.insert(_G.notices, message)
    end
    require("pantry").setup({ search = { scrollbar = { min_width = 0, min_height = 0 } } })
    vim.api.nvim_create_autocmd("User", {
      pattern = "PantrySearch",
      callback = function()
        table.insert(_G.statuses, require("pantry.search").status())
      end,
    })
  ]])
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "foo", "x", "foo" })
    Helpers.type_keys("/foo<CR>")
    eq(1, #floats())
    eq({ "2/2" }, n.exec_lua("return _G.statuses"))
    eq({}, n.exec_lua("return _G.notices"))
    Helpers.type_keys("n")
    eq({ "Search hit the bottom and continued at the top" }, n.exec_lua("return _G.notices"))
    n.command("nohlsearch")
    eq(0, #floats())
    eq({ "2/2", "1/2", "" }, n.exec_lua("return _G.statuses"))
  end)

  t.it("with complete on, suggestions open by themselves in a search, and only Tab takes one", function()
    n.exec_lua([[require("pantry").setup({ search = { scrollbar = false, complete = true } })]])
    n.command("set wildoptions+=pum")
    n.api.nvim_set_option_value("wildmode", "longest:full", {})
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "alpha beta", "foobar football", "x" })
    local typed = function(keys)
      Helpers.type_keys(keys)
      return { n.fn.getcmdline(), n.fn.pumvisible(), n.api.nvim_get_option_value("wildmode", {}) }
    end
    eq({ "fo", 1, "noselect,full" }, typed("/fo"))
    eq({ "foobar", 1, "noselect,full" }, typed("<Tab>"))
    eq({ "fo", 1, "noselect,full" }, typed("<S-Tab>"))
    eq({ "", 0, "longest:full" }, typed("<Esc>"))
    eq({ "", 1 }, { n.fn.getreg("/"), n.api.nvim_get_vvar("hlsearch") })
    Helpers.type_keys("/fo<CR>")
    eq({ "fo", "longest:full" }, { n.fn.getreg("/"), n.api.nvim_get_option_value("wildmode", {}) })
    eq({ "fo", 0, "noselect,full" }, typed("/f<Up>"))
    Helpers.type_keys("<Esc>")
    n.command("nohlsearch")
    Helpers.type_keys("/alp", "<Esc>")
    eq({ "fo", 0 }, { n.fn.getreg("/"), n.api.nvim_get_vvar("hlsearch") })
    eq({ "e", 0, "longest:full" }, typed(":e"))
  end)

  t.it("the same cached pattern follows native case between typed and word searches", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "Foo foo", "x", "FOO" })
    n.command("set ignorecase smartcase")
    n.exec_lua([[require("pantry.search").setup({ scrollbar = false, complete = false })]])
    Helpers.type_keys([[/\<lt>Foo\><CR>]])
    local pattern = n.fn.getreg("/")
    eq([[\<Foo\>]], pattern)
    eq("1/1", n.exec_lua([[return require("pantry.search").status()]]))

    Helpers.type_keys("*")

    eq(pattern, n.fn.getreg("/"))
    eq("2/3", n.exec_lua([[return require("pantry.search").status()]]))

    Helpers.type_keys([[/\<lt>Foo\><CR>]])

    eq("1/1", n.exec_lua([[return require("pantry.search").status()]]))
  end)

  t.it("a typed search numbers the matches and draws the scrollbar, and go() moves both", function()
    n.exec_lua(
      [[require("pantry").setup({ search = { numbers = true, scrollbar = { min_width = 0, min_height = 0 } } })]]
    )
    n.api.nvim_set_option_value("lines", 11, {})
    n.api.nvim_set_option_value("columns", 40, {})
    local lines = {}
    for row = 1, 40 do
      lines[row] = (row == 1 or row == 20 or row == 40) and "foo" or "x"
    end
    n.api.nvim_buf_set_lines(0, 0, -1, false, lines)
    local letters = { Track = ".", Thumb = "#", [""] = "-", Current = "=" }
    local scrollbar = function()
      local buf = n.api.nvim_win_get_buf(floats()[1])
      local marks = n.api.nvim_buf_get_extmarks(buf, -1, 0, -1, { details = true })
      return table.concat(vim.tbl_map(function(mark)
        return letters[mark[4].hl_group:gsub("^PantrySearchScrollbar", "")]
      end, marks))
    end
    Helpers.type_keys("/foo<CR>")
    eq({ 15, 24 }, { n.fn.line("w0"), n.fn.line("w$") })
    eq("-..#=#...-", scrollbar())
    eq("foo‹2›  2/3", screen.line(6))
    n.exec_lua([[require("pantry.search").go(3)]])
    eq("-...-..##=", scrollbar())
    eq("foo‹3›  3/3", screen.line(10))
  end)
end)
