local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local open_vars = function()
  local root = v.project({ ["group_vars/all/vars.yml"] = vim.list_extend({ "---" }, v.inline("db_password")) })
  v.setup()
  n.command("edit " .. root .. "/group_vars/all/vars.yml")
  return root
end

t.describe("ansible vault values", function()
  Helpers.new_child()

  t.it("K on an inline !vault value shows it in a float, and nowhere else", function()
    v.needs_ansible()
    open_vars()
    n.api.nvim_win_set_cursor(0, { 4, 4 })
    local window, jumps = n.api.nvim_get_current_win(), n.fn.getjumplist()

    Helpers.type_keys("K")
    v.wait_float()

    eq(
      { { { v.SECRETS.inline } }, window, jumps, {} },
      { v.floats(), n.api.nvim_get_current_win(), n.fn.getjumplist(), v.leaks() }
    )
  end)

  t.it("the value float closes when the cursor moves", function()
    v.needs_ansible()
    open_vars()
    n.api.nvim_win_set_cursor(0, { 2, 0 })
    Helpers.type_keys("K")
    v.wait_float()

    Helpers.type_keys("j")

    v.wait_for(
      "return #vim.tbl_filter(function(w) return vim.api.nvim_win_get_config(w).relative ~= '' end, vim.api.nvim_list_wins()) == 0"
    )
  end)
end)
