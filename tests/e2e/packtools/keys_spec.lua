local t = require("test.testutil")
local Helpers = require("tests.helpers")
local repos = require("tests.helpers.packtools_repos")
local n = Helpers.n

local typed = function(keys)
  n.exec_lua("vim.api.nvim_feedkeys(vim.keycode(...), 'mtx', false)", keys)
end

local plugin = {
  "vim.g.keyed = (vim.g.keyed or 0) + 1",
  "vim.keymap.set('n', '<Plug>(PtCount)', '<cmd>lua vim.g.count = vim.v.count<cr>')",
  "vim.keymap.set('n', '<Plug>(PtRegister)', '<cmd>lua vim.g.register = vim.v.register<cr>')",
  "vim.keymap.set('x', '<Plug>(PtRange)', ':<C-u>lua vim.g.range = { vim.fn.line(\"\\'<\"), vim.fn.line(\"\\'>\") }<cr>')",
  "vim.keymap.set('o', '<Plug>(PtDown)', 'j')",
}

local setup = [[
  require("pantry.packtools").setup({
    plugins = {
      {
        src = ...,
        when = { event = "User", pattern = "Never" },
        setup = function()
          vim.cmd("new")
          vim.api.nvim_buf_set_lines(0, 0, -1, false, { "from setup" })
          vim.g.setup_buffer = vim.api.nvim_get_current_buf()
          vim.cmd("wincmd p")
        end,
        keys = {
          { ",c", "<Plug>(PtCount)", desc = "Count" },
          { ",r", "<Plug>(PtRegister)" },
          { ",v", "<Plug>(PtRange)", mode = "x" },
          { ",j", "<Plug>(PtDown)", mode = "o" },
        },
      },
    },
  })
]]

t.describe("packtools keys through the real vim.pack", function()
  local home

  t.before_each(function()
    home = repos.home()
    local repo = repos.repository(home, "keyed", { ["plugin/keyed.lua"] = plugin })
    repos.start(home)
    n.exec_lua(setup, repo)
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("loads the plugin on a key and keeps the count typed before it", function()
    typed("3,c")

    t.eq({ 1, 3 }, { n.exec_lua("return vim.g.keyed"), n.exec_lua("return vim.g.count") })
  end)

  t.it("keeps the register typed before a key", function()
    typed('"a,r')

    t.eq("a", n.exec_lua("return vim.g.register"))
  end)

  t.it("runs a visual key over the selected lines", function()
    n.exec_lua("vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'a', 'b', 'c', 'd' })")

    typed("jVj,v")

    t.eq({ 2, 3 }, n.exec_lua("return vim.g.range"))
  end)

  t.it("runs an operator-pending key as the operator's motion", function()
    n.exec_lua("vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'a', 'b', 'c', 'd', 'e' })")

    typed("d,j")

    t.eq({ "c", "d", "e" }, n.exec_lua("return vim.api.nvim_buf_get_lines(0, 0, -1, false)"))
  end)

  t.it("repeats an operator-pending key with dot", function()
    n.exec_lua("vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'a', 'b', 'c', 'd', 'e' })")
    typed("d,j")

    typed(".")

    t.eq({ "e" }, n.exec_lua("return vim.api.nvim_buf_get_lines(0, 0, -1, false)"))
  end)

  t.it("runs a setup that opens a window and sets a line when its key is first pressed", function()
    typed("3,c")

    t.eq({ 2, { "from setup" }, 3 }, {
      n.exec_lua("return #vim.api.nvim_tabpage_list_wins(0)"),
      n.exec_lua("return vim.api.nvim_buf_get_lines(vim.g.setup_buffer, 0, -1, false)"),
      n.exec_lua("return vim.g.count"),
    })
  end)

  t.it("loads nothing on a key once a new setup has left its plugin out", function()
    n.exec_lua("require('pantry.packtools').setup({ plugins = {} })")

    typed("3,c")

    t.eq(vim.NIL, n.exec_lua("return vim.g.keyed"))
  end)

  t.it("loads nothing on a key once the jar is disabled", function()
    n.exec_lua("require('pantry.packtools').disable()")

    typed("3,c")

    t.eq(vim.NIL, n.exec_lua("return vim.g.keyed"))
  end)

  t.it("leaves no <Plug> mapping of its own once the jar is disabled", function()
    typed("3,c")

    n.exec_lua("require('pantry.packtools').disable()")

    t.eq(
      {},
      n.exec_lua([[
      local lhs = vim.tbl_map(function(map) return map.lhs end, vim.fn.maplist())
      return vim.tbl_filter(function(found) return found:find("packtools", 1, true) end, lhs)
    ]])
    )
  end)
end)
