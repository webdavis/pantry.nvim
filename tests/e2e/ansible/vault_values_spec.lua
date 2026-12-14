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

local float_buffer = function()
  return n.exec_lua([[
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_get_config(win).relative ~= "" then
        return vim.api.nvim_win_get_buf(win)
      end
    end
  ]])
end

t.describe("ansible vault values", function()
  Helpers.new_child()

  t.it("the K float of a !vault value writes nothing to any file", function()
    v.needs_ansible()
    local root = open_vars()
    n.api.nvim_win_set_cursor(0, { 4, 4 })
    Helpers.type_keys("K")
    v.wait_float()

    n.command("sbuffer " .. float_buffer())
    n.command("silent! write " .. root .. "/kfloat.yml")
    n.command("silent! write! " .. root .. "/kfloat2.yml")
    n.command("silent! 1write " .. root .. "/kfloat3.yml")

    eq({ {}, "ansible: a decrypted value is not written to a file." }, {
      v.files_holding(v.SECRETS.inline, { root }),
      v.notices()[1],
    })
  end)

  t.it("disable closes the K float and every window that shows its buffer", function()
    v.needs_ansible()
    open_vars()
    n.api.nvim_win_set_cursor(0, { 4, 4 })
    Helpers.type_keys("K")
    v.wait_float()
    local buf = float_buffer()
    n.command("sbuffer " .. buf)

    n.exec_lua([[require("pantry.ansible").disable()]])

    eq(false, n.api.nvim_buf_is_valid(buf))
  end)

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
