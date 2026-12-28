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
    vim.fn.writefile(
      vim.list_extend({ "source scripts/minimal_init.lua", "cd " .. vim.fn.fnameescape(root) }, commands or {}),
      init
    )
    n.clear({ args = { "-u", init } })
    n.exec_lua(([[require("pantry").setup({ foyer = %s })]]):format(options or "{}"))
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
    start({ "set lines=10" }, ("{ pins = false, actions = { %s } }"):format(table.concat(actions, ", ")))
    foyer()
    Helpers.type_keys("G", "<CR>")

    local last, height = n.fn.line("$"), n.api.nvim_win_get_height(0)
    n.api.nvim_input(("<ScrollWheelDown><20,1>"):rep(5))
    n.exec_lua("vim.wait(20)")

    eq({ true, last - height + 1 }, { last > height, n.fn.line("w0") })
  end)
end)
