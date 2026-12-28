local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

local FOOTER = "q close   Enter open   j/k select"

t.describe("foyer among other windows and settings", function()
  local screen = Helpers.screen()

  local start = function(commands, options)
    local root = vim.uv.fs_realpath(vim.fn.tempname():match("^(.*)/")) .. "/" .. vim.fs.basename(vim.fn.tempname())
    vim.fn.mkdir(root, "p")
    vim.fn.writefile({}, root .. "/README.md")
    local init = vim.fn.tempname() .. ".vim"
    local config = { "source scripts/minimal_init.lua", "cd " .. vim.fn.fnameescape(root) }
    vim.list_extend(config, commands or {})
    table.insert(config, ("lua require('pantry').setup({ foyer = %s })"):format(options or "{ autoopen = false }"))
    vim.fn.writefile(config, init)
    n.clear({ args = { "-u", init } })
  end

  local foyer = function()
    n.command("Foyer")
  end

  local row_of = function(text)
    for row = 1, n.api.nvim_get_option_value("lines", {}) do
      if screen.line(row):find(text, 1, true) then
        return row
      end
    end
  end

  t.it("the footer takes no border from 'winborder'", function()
    start({ "set winborder=rounded" })

    foyer()

    eq(
      { row_of(FOOTER), "", "" },
      { row_of("README.md") + 2, screen.line(row_of(FOOTER) - 1), screen.line(row_of(FOOTER) + 1) }
    )
  end)

  t.it("fold settings of your own hide no row", function()
    start({ "set foldmethod=indent foldlevel=0 shiftwidth=1" })

    foyer()

    eq("r  README.md", screen.line(row_of("README.md") or 1))
    Helpers.type_keys("q")
    eq(true, n.api.nvim_get_option_value("foldenable", { win = 0 }))
  end)

  t.it("the mouse wheel moves nothing while every row fits, sideways or down", function()
    start()
    foyer()
    local row = row_of("README.md")

    for _, direction in ipairs({ "down", "down", "right", "right" }) do
      n.api.nvim_input_mouse("wheel", direction, "", 0, 5, 20)
      n.api.nvim_eval("1")
    end

    eq(
      { topline = 1, leftcol = 0 },
      n.exec_lua(function()
        vim.wait(20)
        local view = vim.fn.winsaveview()
        return { topline = view.topline, leftcol = view.leftcol }
      end)
    )
    eq(row, row_of("README.md"))
  end)

  t.it("a section that you expand past the window scrolls to its last line and no further", function()
    local actions = {}
    for letter in ("abcdefghilmnop"):gmatch(".") do
      table.insert(actions, ("%s = { desc = 'action %s', action = function() end }"):format(letter, letter))
    end
    start(
      { "set lines=10" },
      ("{ autoopen = false, pins = false, actions = { %s } }"):format(table.concat(actions, ", "))
    )
    foyer()
    Helpers.type_keys("G", "<CR>")

    local last, height = n.fn.line("$"), n.api.nvim_win_get_height(0)
    n.api.nvim_input(("<ScrollWheelDown><20,1>"):rep(5))
    n.exec_lua("vim.wait(20)")

    eq({ true, last - height + 1 }, { last > height, n.fn.line("w0") })
  end)

  local OPEN_FLOAT = [[lua vim.api.nvim_open_win(vim.api.nvim_create_buf(false, true), true, ]]
    .. [[{ relative = "editor", row = 3, col = 10, width = 40, height = 5 })]]

  local where = function()
    return n.exec_lua(function()
      local win = vim.fn.win_findbuf(vim.fn.bufnr("pantry://foyer"))[1]
      return {
        shown_in_float = win and vim.api.nvim_win_get_config(win).relative ~= "",
        focused = win == vim.api.nvim_get_current_win(),
      }
    end)
  end

  t.it(":Foyer from a float shows the screen in the window under it", function()
    start()
    n.command(OPEN_FLOAT)

    foyer()

    eq({ shown_in_float = false, focused = true }, where())
  end)

  t.it(":Foyer from a window that keeps its buffer shows the screen in another window", function()
    start()
    n.command("vsplit | enew | set winfixbuf")

    foyer()

    eq({ shown_in_float = false, focused = true }, where())
    eq(false, n.api.nvim_get_option_value("winfixbuf", { win = 0 }))
  end)

  t.it(":Foyer says so when no window can show the screen", function()
    start()
    n.exec_lua([[vim.notify = function(message) _G.notice = message end]])
    n.command("set winfixbuf")

    foyer()

    eq("No window here can show the foyer screen", n.exec_lua("return _G.notice"))
  end)

  t.it("the start screen goes under a float that is focused at start, and leaves the focus there", function()
    start({ "autocmd VimEnter * ++once " .. OPEN_FLOAT }, "{}")
    n.exec_lua(function()
      vim.wait(2000, function()
        return vim.fn.bufnr("pantry://foyer") ~= -1
      end)
    end)

    eq({ shown_in_float = false, focused = false }, where())
  end)
end)
