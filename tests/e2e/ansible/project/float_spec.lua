local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

t.describe("ansible hover float", function()
  Helpers.new_child()

  t.it("an answer that arrives after K focused the loading float replaces it in place", function()
    local found = n.exec_lua([[
      vim.api.nvim_buf_set_lines(0, 0, -1, false, { "greeting: hello" })
      local float = require("pantry.ansible.project.float").new()
      local shown = float.show({ "Asking Ansible for the final value…" })
      float.show({ "Asking Ansible for the final value…" })

      float.replace(shown, { "Final value for localhost: `hello`", "and a second, longer line" })

      local floats = vim.tbl_filter(function(win)
        return vim.api.nvim_win_get_config(win).relative ~= ""
      end, vim.api.nvim_list_wins())
      return {
        count = #floats,
        title = vim.api.nvim_win_get_config(floats[1]).title,
        width = vim.api.nvim_win_get_width(floats[1]),
        lines = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(floats[1]), 0, -1, false),
        height = vim.api.nvim_win_get_height(floats[1]),
      }
    ]])

    eq({
      count = 1,
      title = { { " Ansible ", "PantryAnsibleHeading" } },
      width = #"Final value for localhost: `hello`" + 2,
      lines = { "Final value for localhost: `hello`", "and a second, longer line" },
      height = 2,
    }, found)
  end)
end)
