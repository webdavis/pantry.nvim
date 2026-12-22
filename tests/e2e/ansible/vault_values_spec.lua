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

  t.it(":Ansible vault encrypt-value encrypts under the project's vault ID", function()
    v.needs_ansible()
    local root = v.project({ ["vars.yml"] = { "api_token: MARKER-plain-23" } }, { password = "identity" })
    v.setup()
    n.command("edit " .. root .. "/vars.yml")

    n.command("Ansible vault encrypt-value")

    local lines = v.lines()
    eq({ "  $ANSIBLE_VAULT;1.2;AES256;dev", { "MARKER-plain-23" }, {} }, {
      lines[2],
      v.decrypt_text(root, vim.tbl_map(vim.trim, vim.list_slice(lines, 2))),
      v.notices(),
    })
  end)

  t.it(":Ansible vault encrypt-value leaves the plain value in no undo step and no undo file", function()
    v.needs_ansible()
    local root = v.project({ ["vars.yml"] = { "---" } })
    v.setup()
    n.command("set undofile")
    n.command("edit " .. root .. "/vars.yml")
    n.command("normal! oapi_token: MARKER-plain-24")
    n.command("write")

    n.command("Ansible vault encrypt-value")
    n.command("write")
    n.command("silent! normal! uuu")

    eq({ {}, {} }, {
      v.files_holding("MARKER-plain-24", v.child_places(root)),
      vim.tbl_filter(function(line)
        return line:find("MARKER", 1, true) ~= nil
      end, v.lines()),
    })
  end)

  t.it(":Ansible vault encrypt-value leaves the plain value to no U and no undo file", function()
    v.needs_ansible()
    local root = v.project({ ["vars.yml"] = { "---", "api_token: MARKER-plain-25" } })
    v.setup()
    n.command("set undofile")
    n.command("edit " .. root .. "/vars.yml")
    n.api.nvim_win_set_cursor(0, { 2, 0 })

    n.command("Ansible vault encrypt-value")
    n.command("write")
    n.command("silent! normal! U")

    eq({ {}, {} }, {
      v.files_holding("MARKER-plain-25", v.child_places(root)),
      vim.tbl_filter(function(line)
        return line:find("MARKER", 1, true) ~= nil
      end, v.lines()),
    })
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

  t.it("the value float is framed, named after its key and opaque", function()
    v.needs_ansible()
    open_vars()
    n.api.nvim_win_set_cursor(0, { 4, 4 })

    Helpers.type_keys("K")
    v.wait_float()

    local float = n.exec_lua([[
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        local config = vim.api.nvim_win_get_config(win)
        if config.relative ~= "" then
          local buf = vim.api.nvim_win_get_buf(win)
          return {
            config.border[1], config.title[1][1], vim.api.nvim_buf_get_name(buf), vim.bo[buf].filetype,
            vim.wo[win].winblend, config.width, config.title[1][2],
          }
        end
      end
    ]])
    eq({
      "╭",
      " db_password ",
      "ansible://vault-value",
      "pantry-ansible-vault-value",
      0,
      #v.SECRETS.inline + 2,
      "PantryAnsibleHeading",
    }, float)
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
