local Helpers = require("tests.helpers")
local t = require("test.testutil")
local n = Helpers.n
local eq = t.eq
local c = require("tests.helpers.clipboard").copying()

t.describe("clipboard flash among other plugins' highlights", function()
  c.new_child()

  t.it("a copy flashes over text that another plugin highlights", function()
    c.setup("{ flash = { timeout = 10000 }, keys = { gl = 'line' } }")
    c.open({ "one two", "three" })
    local screen = c.flash_screen()
    n.exec_lua([[
      vim.api.nvim_set_hl(0, "Other", { bg = 0xabcdef })
      vim.api.nvim_buf_set_extmark(0, vim.api.nvim_create_namespace("other"), 0, 0, { end_col = 7, hl_group = "Other" })
    ]])

    c.press("gl")

    screen:expect({ any = "{99:%^?one two}" })
  end)

  t.it(
    "a copied line flashes over a line highlight that sets its own text color, and the highlight comes back",
    function()
      c.setup("{ flash = { timeout = 100 }, keys = { gy = 'buffer' } }")
      c.open({ "one", "two", "three" })
      c.flash_screen()
      n.exec_lua([[
      vim.api.nvim_set_hl(0, "Heading", { fg = 0x111111, bg = 0xabcdef })
      vim.api.nvim_buf_set_extmark(0, vim.api.nvim_create_namespace("other"), 0, 0, {
        end_row = 1,
        line_hl_group = "Heading",
      })
    ]])
      local lit = function()
        n.command("redraw")
        return { n.fn.screenattr(1, 1) == n.fn.screenattr(3, 1), n.fn.screenattr(2, 1) == n.fn.screenattr(3, 1) }
      end

      c.press("gy")
      local during = lit()
      n.exec_lua("vim.wait(300)")

      eq({ { true, true }, { false, false } }, { during, lit() })
    end
  )
end)
