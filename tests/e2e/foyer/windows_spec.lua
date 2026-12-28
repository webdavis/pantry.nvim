local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

local FOOTER = "q close   Enter open   j/k select"

t.describe("foyer among other windows and settings", function()
  local screen = Helpers.screen()

  local start = function(commands)
    local root = vim.uv.fs_realpath(vim.fn.tempname():match("^(.*)/")) .. "/" .. vim.fs.basename(vim.fn.tempname())
    vim.fn.mkdir(root, "p")
    vim.fn.writefile({}, root .. "/README.md")
    local init = vim.fn.tempname() .. ".vim"
    vim.fn.writefile(
      vim.list_extend({ "source scripts/minimal_init.lua", "cd " .. vim.fn.fnameescape(root) }, commands or {}),
      init
    )
    n.clear({ args = { "-u", init } })
    n.exec_lua([[require("pantry").setup({ foyer = { ignored = true } })]])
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
end)
