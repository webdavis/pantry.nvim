local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local open_changed = function(columns)
  local root = v.project({ ["group_vars/all/vault.yml"] = v.VAULTS.default })
  v.commit(root)
  v.setup()
  n.command("set columns=" .. columns)
  n.command("edit " .. root .. "/group_vars/all/vault.yml")
  v.wait_decrypted(root .. "/group_vars/all/vault.yml")
  n.api.nvim_buf_set_lines(0, 1, 2, false, { "vault_api_token: MARKER-changed-93" })
  return root
end

local shown = function()
  return n.exec_lua([[
    local sides = {}
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      local buf = vim.api.nvim_win_get_buf(win)
      sides[#sides + 1] = {
        name = vim.api.nvim_buf_get_name(buf),
        lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false),
        diff = vim.wo[win].diff,
        on_disk = vim.bo[buf].buftype ~= "acwrite" or vim.bo[buf].swapfile or vim.bo[buf].undofile,
      }
    end
    return { split = vim.fn.winlayout()[1], sides = sides }
  ]])
end

t.describe("ansible vault diff", function()
  Helpers.new_child()

  t.it("visual K and gx in a vault diff hand no text to another program", function()
    v.needs_ansible()
    open_changed(160)
    n.exec_lua([[
      _G.handed = {}
      vim.api.nvim_create_user_command("Look", function(call)
        table.insert(_G.handed, call.args)
      end, { nargs = "*" })
      vim.o.keywordprg = ":Look"
      vim.ui.open = function(target)
        table.insert(_G.handed, target)
      end
      -- The test Neovim has no default gx, so this one does what it does.
      vim.keymap.set({ "n", "x" }, "gx", function()
        for _, url in ipairs(require("vim.ui")._get_urls()) do
          vim.ui.open(url)
        end
      end)
    ]])
    n.api.nvim_buf_set_lines(0, 1, 2, false, { "vault_api_token: https://MARKER-url-95.example.invalid" })
    n.command("Ansible vault diff")
    n.command("wincmd l")
    n.api.nvim_win_set_cursor(0, { 2, 30 })

    Helpers.type_keys("veK")
    Helpers.type_keys("gx")
    Helpers.type_keys("vEgx")

    eq({}, n.exec_lua("return _G.handed"))
  end)

  t.it("a vault diff pane writes nothing to any file", function()
    v.needs_ansible()
    local root = open_changed(160)
    n.command("Ansible vault diff")
    n.command("wincmd l")

    n.command("silent! write " .. root .. "/copy.yml")
    n.command("silent! 1write " .. root .. "/part.yml")
    n.command("silent! write")

    eq({ {}, false, false, "ansible: a vault diff is not written to a file." }, {
      v.files_holding(v.MARKER, { root }),
      vim.uv.fs_stat(root .. "/copy.yml") ~= nil,
      vim.uv.fs_stat(root .. "/part.yml") ~= nil,
      v.notices()[1],
    })
  end)

  t.it("disable closes the vault diff", function()
    v.needs_ansible()
    open_changed(160)
    local buffers = #n.api.nvim_list_bufs()
    n.command("Ansible vault diff")

    n.exec_lua([[require("pantry.ansible").disable()]])

    eq({ 1, buffers }, { #n.api.nvim_list_tabpages(), #n.api.nvim_list_bufs() })
  end)

  t.it(":Ansible vault diff shows the committed vault beside the changed one, decrypted, and writes nothing", function()
    v.needs_ansible()
    local root = open_changed(160)

    n.command("Ansible vault diff")

    eq({
      split = "row",
      sides = {
        {
          name = "ansible-vault://HEAD:group_vars/all/vault.yml",
          lines = v.SECRETS.default,
          diff = true,
          on_disk = false,
        },
        {
          name = "ansible-vault://group_vars/all/vault.yml",
          lines = { v.SECRETS.default[1], "vault_api_token: MARKER-changed-93" },
          diff = true,
          on_disk = false,
        },
      },
    }, shown())
    eq({ {}, {} }, { v.files_holding(v.MARKER, v.child_places(root)), v.leaks() })
  end)

  t.it("gf and K in a vault diff echo none of its text", function()
    v.needs_ansible()
    open_changed(160)
    n.command("Ansible vault diff")
    n.api.nvim_win_set_cursor(0, { 2, 20 })

    Helpers.type_keys("gf", "K")

    eq({ { "ansible: gf and K do nothing in a vault diff.", "ansible: gf and K do nothing in a vault diff." }, {} }, {
      v.notices(),
      v.leaks(),
    })
  end)

  t.it("puts the two sides one above the other in a narrow editor", function()
    v.needs_ansible()
    open_changed(43)

    n.command("Ansible vault diff")

    eq("col", shown().split)
  end)

  t.it("q closes the diff and leaves no buffer of it behind", function()
    v.needs_ansible()
    open_changed(160)
    local buffers = #n.api.nvim_list_bufs()
    n.command("Ansible vault diff")

    Helpers.type_keys("q")

    eq({ 1, buffers }, { #n.api.nvim_list_tabpages(), #n.api.nvim_list_bufs() })
  end)

  t.it("q goes back to the vault when the diff's tab is the only one", function()
    v.needs_ansible()
    open_changed(160)
    n.command("Ansible vault diff")
    n.command("tabonly")

    Helpers.type_keys("q")

    eq({ 1, 1, "vault.yml" }, { n.fn.tabpagenr("$"), n.fn.winnr("$"), n.fn.expand("%:t") })
  end)

  t.it("q closes the only tab while the vault shows in it and 'switchbuf' reuses windows", function()
    v.needs_ansible()
    open_changed(160)
    n.command("set switchbuf=useopen")
    local buffers = #n.api.nvim_list_bufs()
    n.command("Ansible vault diff")
    n.command("tabonly | split #1 | wincmd p")

    Helpers.type_keys("q")

    eq({ 1, 1, "vault.yml" }, { n.fn.tabpagenr("$"), n.fn.winnr("$"), n.fn.expand("%:t") })
    eq({ false, buffers }, { n.api.nvim_get_option_value("diff", { win = 0 }), #n.api.nvim_list_bufs() })
  end)

  t.it("only the two sides are compared, and not a float of another plugin", function()
    v.needs_ansible()
    open_changed(160)
    n.exec_lua([[
      vim.api.nvim_create_autocmd("TabNew", { callback = function()
        _G.float = vim.api.nvim_open_win(vim.api.nvim_create_buf(false, true), false,
          { relative = "editor", row = 0, col = 0, width = 5, height = 1 })
      end })
    ]])

    n.command("Ansible vault diff")

    eq(false, n.exec_lua("return vim.wo[_G.float].diff"))
  end)

  t.it("a vault with no committed version says so", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    v.setup()
    n.command("set columns=160")
    n.command("edit " .. root .. "/vault.yml")
    v.wait_decrypted(root .. "/vault.yml")

    n.command("Ansible vault diff")

    eq({ "ansible: vault.yml has no committed version to compare with." }, v.notices())
  end)

  t.it("refuses when the diff would go through an external program, which writes both sides to disk", function()
    v.needs_ansible()
    open_changed(160)
    n.command("set diffopt-=internal")

    n.command("Ansible vault diff")

    eq({
      1,
      { "ansible: a vault diff needs Neovim's internal diff: add internal to 'diffopt', leave 'diffexpr' empty." },
    }, { #n.api.nvim_list_tabpages(), v.notices() })
  end)
end)
