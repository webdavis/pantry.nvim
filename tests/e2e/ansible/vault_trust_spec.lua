local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local UNTRUSTED = { trusted_folders = {} }

-- A project whose vault password script leaves a MARK file each time it runs.
local marked = function(files)
  local root = v.project(vim.tbl_extend("keep", files, {
    ["ansible.cfg"] = { "[defaults]", "vault_password_file = pw.sh" },
    ["pw.sh"] = { "#!/bin/sh", 'touch "$(dirname "$0")/MARK-ran"', "echo " .. v.PASSWORD },
  }))
  vim.fn.setfperm(root .. "/pw.sh", "rwxr-xr-x")
  return root
end

local marks = function(root)
  return vim.tbl_map(vim.fs.basename, vim.fn.glob(root .. "/MARK-*", true, true))
end

local answer = function(root, keys)
  v.wait_for_prompt()
  local asked = n.fn.getcmdprompt()
  Helpers.type_keys(keys, "<CR>")
  eq(ansible.question(root), asked)
end

local plain_buffer = function()
  return n.exec_lua([[
    return {
      vim.api.nvim_buf_get_lines(0, 0, -1, false),
      vim.bo.buftype,
      vim.b.pantry_ansible_vault or false,
      #vim.api.nvim_get_autocmds({ event = { "BufWriteCmd", "FileWriteCmd" }, buffer = 0 }),
    }
  ]])
end

t.describe("ansible vault in a folder that is not trusted", function()
  Helpers.new_child()

  t.it("opening a vault asks first, and a no leaves the file as on disk, runs nothing and says so", function()
    v.needs_ansible()
    local root = marked({ ["vault.yml"] = v.VAULTS.default })
    ansible.ui()
    v.setup(UNTRUSTED)

    Helpers.type_keys(":edit " .. root .. "/vault.yml<CR>")
    answer(root, "n")

    eq({ v.VAULTS.default, "", false, 0 }, plain_buffer())
    eq({}, marks(root))
    eq({
      "ansible: vault.yml stays encrypted, as its folder is not trusted. :Ansible trust lets the jar run its programs, then :edit decrypts it.",
    }, v.notices())
  end)

  t.it("a yes decrypts the vault, and the project's next vault opens with no question", function()
    v.needs_ansible()
    local root = marked({ ["vault.yml"] = v.VAULTS.default, ["more.yml"] = v.VAULTS.default })
    ansible.ui()
    v.setup(UNTRUSTED)

    Helpers.type_keys(":edit " .. root .. "/vault.yml<CR>")
    answer(root, "y")
    v.wait_decrypted(root .. "/vault.yml")
    local first = v.lines()
    Helpers.type_keys(":edit " .. root .. "/more.yml<CR>")
    v.wait_decrypted(root .. "/more.yml")

    eq({ v.SECRETS.default, v.SECRETS.default }, { first, v.lines() })
    eq({ "MARK-ran" }, marks(root))
    eq({}, v.leaks())
  end)

  t.it("a trusted folder opens its vaults with no question", function()
    v.needs_ansible()
    local root = marked({ ["vault.yml"] = v.VAULTS.default })
    ansible.ui()
    v.setup({ trusted_folders = { root } })

    Helpers.type_keys(":edit " .. root .. "/vault.yml<CR>")
    v.wait_decrypted(root .. "/vault.yml")

    eq({ v.SECRETS.default, { "MARK-ran" } }, { v.lines(), marks(root) })
  end)

  t.it("with no screen to ask on, a vault stays encrypted and nothing runs", function()
    v.needs_ansible()
    local root = marked({ ["vault.yml"] = v.VAULTS.default })
    v.setup(UNTRUSTED)

    n.command("edit " .. root .. "/vault.yml")

    eq({ v.VAULTS.default, "", false, 0 }, plain_buffer())
    eq({}, marks(root))
  end)

  t.it("after a no, opening vaults asks nothing more, and :edit decrypts them once :Ansible trust says yes", function()
    v.needs_ansible()
    local root = marked({ ["a.yml"] = v.VAULTS.default, ["b.yml"] = v.VAULTS.default })
    ansible.ui()
    v.setup(UNTRUSTED)

    Helpers.type_keys(":edit " .. root .. "/a.yml | tabedit " .. root .. "/b.yml<CR>")
    answer(root, "n")
    Helpers.type_keys(":tabdo edit<CR>")
    local refused = { n.api.nvim_get_mode().mode, plain_buffer()[1], marks(root), #v.notices() }
    Helpers.type_keys(":Ansible trust<CR>")
    answer(root, "y")
    Helpers.type_keys(":tabdo edit<CR>")
    v.wait_decrypted(root .. "/b.yml")
    n.command("tabfirst")

    eq({ "n", v.VAULTS.default, {}, 4 }, refused)
    eq({ "n", true, v.SECRETS.default }, {
      n.api.nvim_get_mode().mode,
      n.exec_lua("return vim.b.pantry_ansible_vault"),
      v.lines(),
    })
  end)

  t.it("vaults restored by a session ask once", function()
    v.needs_ansible()
    local root = marked({ ["a.yml"] = v.VAULTS.default, ["b.yml"] = v.VAULTS.default })
    v.setup({ trusted_folders = { root } })
    n.command("edit " .. root .. "/a.yml")
    n.command("tabedit " .. root .. "/b.yml")
    n.command("mksession " .. root .. "/.session.vim")
    n.clear({ args = { "-u", "scripts/minimal_init.lua" } })
    ansible.ui()
    v.setup(UNTRUSTED)

    Helpers.type_keys(":source " .. root .. "/.session.vim<CR>")
    answer(root, "y")
    v.wait_decrypted(root .. "/b.yml")
    n.command("tabfirst")

    eq({ "n", v.SECRETS.default }, { n.api.nvim_get_mode().mode, v.lines() })
    eq({}, v.leaks())
  end)

  t.it("K on a !vault value asks nothing and runs nothing until the project is trusted with :Ansible trust", function()
    v.needs_ansible()
    local root = marked({ ["group_vars/all/vars.yml"] = vim.list_extend({ "---" }, v.inline("db_password")) })
    ansible.ui()
    v.setup(UNTRUSTED)
    n.command("edit " .. root .. "/group_vars/all/vars.yml")
    n.api.nvim_win_set_cursor(0, { 4, 4 })

    Helpers.type_keys("K")
    local refused = { n.api.nvim_get_mode().mode, marks(root), v.floats() }
    Helpers.type_keys(":Ansible trust<CR>")
    answer(root, "y")
    Helpers.type_keys("K")
    v.wait_float()

    eq({ "n", {}, {} }, refused)
    eq(
      "ansible: K decrypts nothing, as the folder is not trusted. :Ansible trust lets the jar run its programs.",
      v.notices()[1]
    )
    eq({ { { v.SECRETS.inline } }, { "MARK-ran" } }, { v.floats(), marks(root) })
  end)

  t.it("gf on a vault_ variable asks nothing and opens no vault", function()
    v.needs_ansible()
    local root = marked({
      ["group_vars/all/vars.yml"] = { "---", 'api_token: "{{ vault_api_token }}"' },
      ["group_vars/all/vault.yml"] = v.VAULTS.default,
    })
    ansible.ui()
    v.setup(UNTRUSTED)
    n.command("edit " .. root .. "/group_vars/all/vars.yml")
    n.api.nvim_win_set_cursor(0, { 2, 20 })

    Helpers.type_keys("gf")

    eq({ "n", root .. "/group_vars/all/vars.yml", {} }, {
      n.api.nvim_get_mode().mode,
      n.api.nvim_buf_get_name(0),
      marks(root),
    })
  end)

  t.it("a vault command asks each time until a yes", function()
    v.needs_ansible()
    local root = marked({ ["group_vars/all/vars.yml"] = vim.list_extend({ "---" }, v.inline("db_password")) })
    ansible.ui()
    v.setup(UNTRUSTED)
    n.command("edit " .. root .. "/group_vars/all/vars.yml")
    n.api.nvim_win_set_cursor(0, { 4, 4 })

    Helpers.type_keys(":Ansible vault edit<CR>")
    answer(root, "n")
    local refused = marks(root)
    Helpers.type_keys(":Ansible vault edit<CR>")
    answer(root, "y")
    v.wait_float()

    eq({ {}, { "MARK-ran" } }, { refused, marks(root) })
  end)

  t.it("a macro that opens a vault is answered no, the vault stays encrypted and the macro's keys still run", function()
    v.needs_ansible()
    local root = marked({ ["vault.yml"] = v.VAULTS.default })
    ansible.ui()
    v.setup(UNTRUSTED)
    n.fn.setreg("q", ":edit " .. root .. "/vault.yml\ry\r:let g:after = 1\r")

    Helpers.type_keys("@q")
    local finished = vim.wait(30000, function()
      return n.eval("get(g:, 'after', 0)") == 1
    end, 50)

    eq({ true, "n", v.VAULTS.default, {} }, { finished, n.api.nvim_get_mode().mode, plain_buffer()[1], marks(root) })
  end)

  t.it(":Ansible trust run by :normal answers no instead of waiting for keys", function()
    local root = marked({})
    ansible.ui()
    v.setup(UNTRUSTED)
    n.command("cd " .. root)

    n.command('execute "normal! :Ansible trust\\<CR>"')

    eq({ "n", false }, {
      n.api.nvim_get_mode().mode,
      n.exec_lua("return require('pantry.ansible.trust').approved(...)", root),
    })
  end)

  t.it("quickfix navigation into a vault asks, and a yes decrypts it with no Press ENTER prompt", function()
    v.needs_ansible()
    local root = marked({ ["vault.yml"] = v.VAULTS.default })
    ansible.ui()
    v.setup(UNTRUSTED)
    n.fn.setqflist({ { filename = root .. "/vault.yml", lnum = 1 } })

    Helpers.type_keys(":cfirst<CR>")
    answer(root, "y")
    v.wait_decrypted(root .. "/vault.yml")

    eq({ "n", v.SECRETS.default, { "MARK-ran" } }, { n.api.nvim_get_mode().mode, v.lines(), marks(root) })
  end)

  t.it(":argdo over two vaults asks once, and a no leaves both as on disk", function()
    v.needs_ansible()
    local root = marked({ ["a.yml"] = v.VAULTS.default, ["b.yml"] = v.VAULTS.default })
    ansible.ui()
    v.setup(UNTRUSTED)
    n.command("argadd " .. root .. "/a.yml " .. root .. "/b.yml")

    Helpers.type_keys(":argdo sleep 20m<CR>")
    answer(root, "n")

    local both = vim.wait(30000, function()
      return #v.notices() == 2
    end, 50)
    eq({ true, "n", {} }, { both, n.api.nvim_get_mode().mode, marks(root) })
    eq({ v.VAULTS.default, v.VAULTS.default }, {
      n.fn.getbufline(root .. "/a.yml", 1, "$"),
      n.fn.getbufline(root .. "/b.yml", 1, "$"),
    })
  end)

  t.it("a vault opened in a trusted folder still saves with no question after setup drops the folder", function()
    v.needs_ansible()
    local root = marked({ ["vault.yml"] = v.VAULTS.default })
    ansible.ui()
    v.setup({ trusted_folders = { root } })
    n.command("edit " .. root .. "/vault.yml")
    v.wait_decrypted(root .. "/vault.yml")
    v.setup(UNTRUSTED)
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "changed: yes" })

    Helpers.type_keys(":write<CR>")
    ansible.wait_for("return not vim.bo.modified")

    eq({ "n", { "changed: yes" } }, { n.api.nvim_get_mode().mode, v.decrypt(root .. "/vault.yml") })
  end)

  t.it("the vault diff runs no git of an untrusted repository whose config and attributes run programs", function()
    v.needs_ansible()
    local root = marked({ ["vault.yml"] = v.VAULTS.default, ["plain.yml"] = { "plain: yes" } })
    v.commit(root)
    local hook = root .. "/hook.sh"
    vim.fn.writefile({ "#!/bin/sh", 'touch "$(dirname "$0")/MARK-$1"', "cat" }, hook)
    vim.fn.setfperm(hook, "rwxr-xr-x")
    vim.fn.writefile({ "*.yml diff=evil filter=evil" }, root .. "/.gitattributes")
    vim.fn.writefile({
      "[core]",
      ("  fsmonitor = %s fsmonitor"):format(hook),
      ("  pager = %s pager"):format(hook),
      '[diff "evil"]',
      ("  textconv = %s textconv"):format(hook),
      '[filter "evil"]',
      ("  smudge = %s smudge"):format(hook),
    }, root .. "/.git/config", "a")
    local shim = root .. "/bin/git"
    vim.fn.mkdir(root .. "/bin", "p")
    local real = vim.fn.exepath("git")
    vim.fn.writefile({ "#!/bin/sh", ("touch %s/MARK-git"):format(root), ('exec %s "$@"'):format(real) }, shim)
    vim.fn.setfperm(shim, "rwxr-xr-x")
    n.exec_lua("vim.env.PATH = ... .. ':' .. vim.env.PATH", root .. "/bin")
    v.setup(UNTRUSTED)

    n.command("edit " .. root .. "/vault.yml")
    n.command("Ansible vault diff")
    n.command("edit " .. root .. "/plain.yml")
    n.command("Ansible vault diff")

    eq({}, marks(root))
  end)
end)
