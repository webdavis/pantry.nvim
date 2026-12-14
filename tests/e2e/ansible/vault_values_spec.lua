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

  t.it(":Ansible vault edit changes an inline value in place, encrypted, and writes nothing to disk", function()
    v.needs_ansible()
    local root = open_vars()
    n.api.nvim_win_set_cursor(0, { 2, 0 })
    n.command("Ansible vault edit")
    local shown = v.lines()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "MARKER-edited-88" })

    n.command("write")

    v.wait_for("return vim.api.nvim_get_current_win() == 1000")
    local lines = v.lines()
    eq({
      { v.SECRETS.inline },
      "db_password: !vault |",
      { "MARKER-edited-88" },
      {},
    }, {
      shown,
      lines[2],
      v.decrypt_text(root, vim.tbl_map(vim.trim, vim.list_slice(lines, 3))),
      v.files_holding(v.MARKER, v.child_places(root)),
    })
  end)

  t.it(":Ansible vault encrypt-value turns the plain value under the cursor into an inline !vault value", function()
    v.needs_ansible()
    local root = v.project({ ["group_vars/all/vars.yml"] = { "---", '  - api_token: "MARKER-plain-21"' } })
    v.setup()
    n.command("edit " .. root .. "/group_vars/all/vars.yml")
    n.api.nvim_win_set_cursor(0, { 2, 0 })

    n.command("Ansible vault encrypt-value")

    local lines = v.lines()
    eq({ "  - api_token: !vault |", "      $ANSIBLE_VAULT;1.1;AES256", { "MARKER-plain-21" } }, {
      lines[2],
      lines[3],
      v.decrypt_text(root, vim.tbl_map(vim.trim, vim.list_slice(lines, 3))),
    })
  end)
end)
