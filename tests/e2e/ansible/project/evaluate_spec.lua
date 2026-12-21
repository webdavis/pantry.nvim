local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local project = require("tests.helpers.ansible_project")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local float_has = function(text)
  ansible.wait_for(
    [[
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_get_config(win).relative ~= "" then
        local lines = table.concat(vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false), "\n")
        return lines:find(arg, 1, true) ~= nil
      end
    end
  ]],
    text
  )
end

local VAULT = {
  "$ANSIBLE_VAULT;1.1;AES256",
  "66386230313530336230386663306634663537306264353239623734363237366136616333636634",
  "6331353439393338363366393435666334366337613561380a313739613336363262663638646262",
  "35386661376230343136623264633437656336383332303534346537343833633033666434363739",
  "3564353235323736340a393036363232323237313663653763663832303566653132633365373861",
  "30393234353566363230366632623738323831383961653838633534363161633563",
}

local scratch = function(cfg, trusted)
  local root = ansible.project({
    ["ansible.cfg"] = cfg or { "[defaults]", "inventory = inventory.ini", "vault_password_file = scratch-pw.txt" },
    ["scratch-pw.txt"] = { "scratch-pw" },
    ["group_vars/all/plain.yml"] = { "wrapped: '{{ secret }}'" },
    ["group_vars/all/vault.yml"] = VAULT,
    ["site.yml"] = {
      "- hosts: local",
      "  vars:",
      "    port: 80",
      "  tasks:",
      '    - debug: msg="{{ port + 1 }} {{ wrapped }}"',
    },
  })
  project.tools(root)
  ansible.setup({ keys = { ["<leader>ae"] = "evaluate" }, trusted_folders = trusted and { root } or nil })
  n.command("edit " .. root .. "/site.yml")
  return root
end

local question = function()
  ansible.wait_for("return vim.api.nvim_get_mode().mode == 'c'")
  return n.fn.getcmdprompt()
end

local pick_and_agree = function()
  ansible.wait_for("return vim.api.nvim_get_current_line():find('localhost', 1, true) ~= nil")
  Helpers.type_keys("<CR>")
  question()
  Helpers.type_keys("y", "<CR>")
end

local float_text = function()
  return n.exec_lua([[
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_get_config(win).relative ~= "" then
        return table.concat(vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false), "\n")
      end
    end
    return ""
  ]])
end

t.describe("ansible evaluate", function()
  Helpers.new_child()

  t.it("the evaluate key asks for a host and once whether to run the project, then shows the value", function()
    ansible.needs_ansible()
    scratch()
    n.fn.cursor(5, 24)

    Helpers.type_keys("<Bslash>ae")
    ansible.wait_for("return vim.api.nvim_get_current_line():find('localhost', 1, true) ~= nil")
    Helpers.type_keys("<CR>")
    local asked = question()
    Helpers.type_keys("y", "<CR>")
    float_has("**{{ port + 1 }}**\nValue for localhost: `81`")
    n.command("fclose!")
    n.fn.cursor(5, 22)
    Helpers.type_keys("v", "e", "<Bslash>ae")
    ansible.wait_for("return vim.api.nvim_get_current_line():find('localhost', 1, true) ~= nil")
    Helpers.type_keys("<CR>")

    eq("This runs the project's inventory and plugins. Continue? [y/N] ", asked)
    float_has("**{{ port }}**\nValue for localhost: `80`")
  end)

  t.it("K on a variable names the evaluate key, and after an evaluation shows the value it gave", function()
    ansible.needs_ansible()
    scratch()
    n.fn.cursor(5, 22)
    n.feed("K")
    local before = float_text()
    n.command("fclose!")

    Helpers.type_keys("v", "e", "<Bslash>ae")
    pick_and_agree()
    float_has("Value for localhost: `80`")
    n.command("fclose!")
    n.fn.cursor(5, 22)
    n.feed("K")

    t.matches("^%*%*port%*%*\n`<leader>ae` shows its value for a host%.\n", before)
    t.matches("^%*%*port%*%*\nFinal value for localhost: `80`\n", float_text())
  end)

  t.it("evaluating the same expression for the same host again shows its value again", function()
    ansible.needs_ansible()
    scratch()
    n.fn.cursor(5, 24)
    Helpers.type_keys("<Bslash>ae")
    pick_and_agree()
    float_has("Value for localhost: `81`")
    n.command("fclose!")

    Helpers.type_keys("<Bslash>ae")
    ansible.wait_for("return vim.api.nvim_get_current_line():find('localhost', 1, true) ~= nil")
    Helpers.type_keys("<CR>")

    float_has("**{{ port + 1 }}**\nValue for localhost: `81`")
  end)

  t.it("a value that comes from a vault is never decrypted or shown", function()
    ansible.needs_ansible()
    local root = scratch()
    n.fn.cursor(5, 37)

    Helpers.type_keys("<Bslash>ae")
    pick_and_agree()

    float_has("No value for localhost. 'secret' is undefined. It may come from a vault file")
    eq(nil, float_text():find("s3cret", 1, true))
    eq({}, vim.fn.glob(root .. "/.pantry-eval-*", true, true))
  end)

  t.it("a query runs none of the callbacks the project enables, and uses no fact cache", function()
    ansible.needs_ansible()
    local root = scratch({
      "[defaults]",
      "inventory = inventory.ini",
      "callbacks_enabled = junit",
      "fact_caching = jsonfile",
      "fact_caching_connection = facts",
    })
    n.exec_lua("vim.env.JUNIT_OUTPUT_DIR = ...", root .. "/junit")
    n.fn.cursor(5, 24)

    Helpers.type_keys("<Bslash>ae")
    pick_and_agree()

    float_has("Value for localhost: `81`")
    eq({ false, false }, { vim.uv.fs_stat(root .. "/junit") ~= nil, vim.uv.fs_stat(root .. "/facts") ~= nil })
  end)

  t.it("in a uv project whose environment does not exist yet, evaluating says so and creates none", function()
    local root =
      ansible.project({ ["uv.lock"] = { "version = 1" }, ["site.yml"] = { "- hosts: all", "  vars:", "    port: 80" } })
    ansible.setup({ keys = { ["<leader>ae"] = "evaluate" } })
    n.command("edit " .. root .. "/site.yml")
    n.fn.cursor(3, 5)

    Helpers.type_keys("<Bslash>ae")
    pick_and_agree()

    float_has("The project's environment does not exist yet. Run uv sync in the project, then ask again.")
    eq(nil, vim.uv.fs_stat(root .. "/.venv"))
  end)

  t.it("the playbook of a query cut short by a killed Neovim is removed by the next setup", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all", "  tasks:", "    - debug: msg={{ port }}" } })
    local bin = root .. "/.venv/bin/"
    vim.fn.mkdir(bin, "p")
    vim.fn.writefile(
      { "#!/bin/sh", "printf '@all:\\n  |--@ungrouped:\\n  |  |--localhost\\n'" },
      bin .. "ansible-inventory"
    )
    vim.fn.writefile({ "#!/bin/sh", "while kill -0 $PPID 2>/dev/null; do sleep 0.1; done" }, bin .. "ansible-playbook")
    vim.fn.setfperm(bin .. "ansible-inventory", "rwxr-xr-x")
    vim.fn.setfperm(bin .. "ansible-playbook", "rwxr-xr-x")
    local state = vim.fn.tempname()
    local setup = function()
      n.exec_lua(
        "vim.env.XDG_STATE_HOME = ...; require('pantry').setup({ yamlect = {}, ansible = { keys = { ['<leader>ae'] = 'evaluate' } } })",
        state
      )
    end
    setup()
    n.command("edit " .. root .. "/site.yml")
    n.fn.cursor(3, 22)
    Helpers.type_keys("<Bslash>ae")
    pick_and_agree()
    ansible.wait_for("return #vim.fn.glob(arg .. '/.pantry-eval-*', true, true) == 1", root)
    vim.uv.kill(n.fn.getpid(), "sigkill")

    n.clear({ args = { "-u", "scripts/minimal_init.lua" } })
    setup()

    eq({}, vim.fn.glob(root .. "/.pantry-eval-*", true, true))
  end)

  t.it("evaluate in a decrypted vault hands none of its text to Ansible and says why", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    ansible.setup({ keys = { ["<leader>ae"] = "evaluate" } })
    n.command("edit " .. root .. "/vault.yml")
    v.wait_decrypted(root .. "/vault.yml")

    Helpers.type_keys("V", "<Bslash>ae")

    eq("ansible: this action reads no decrypted vault", ansible.notices()[#ansible.notices()])
    eq({ true, "n" }, { n.exec_lua("return vim.b.pantry_ansible_vault"), n.api.nvim_get_mode().mode })
    eq({}, v.files_holding(v.MARKER, { root }))
    eq({}, v.leaks())
  end)

  t.it("in a trusted folder, evaluate runs the project without a question", function()
    ansible.needs_ansible()
    scratch(nil, true)
    n.fn.cursor(5, 24)

    Helpers.type_keys("<Bslash>ae")
    ansible.wait_for("return vim.api.nvim_get_current_line():find('localhost', 1, true) ~= nil")
    Helpers.type_keys("<CR>")

    float_has("**{{ port + 1 }}**\nValue for localhost: `81`")
  end)
end)
