local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local VAULT = {
  "$ANSIBLE_VAULT;1.1;AES256",
  "66386230313530336230386663306634663537306264353239623734363237366136616333636634",
  "6331353439393338363366393435666334366337613561380a313739613336363262663638646262",
  "35386661376230343136623264633437656336383332303534346537343833633033666434363739",
  "3564353235323736340a393036363232323237313663653763663832303566653132633365373861",
  "30393234353566363230366632623738323831383961653838633534363161633563",
}

local scratch = function()
  local root = ansible.project({
    ["ansible.cfg"] = { "[defaults]", "inventory = inventory.ini", "vault_password_file = scratch-pw.txt" },
    ["scratch-pw.txt"] = { "scratch-pw" },
    ["inventory.ini"] = {
      "[web]",
      "localhost ansible_connection=local ansible_python_interpreter=auto_silent",
      "mouse",
    },
    ["group_vars/all/plain.yml"] = { "greeting: hello", "wrapped: '{{ secret }}'" },
    ["group_vars/all/vault.yml"] = VAULT,
    ["site.yml"] = {
      "- hosts: web:!mouse",
      "  vars:",
      "    port: 80",
      "  tasks:",
      '    - debug: msg="{{ greeting }} {{ port }} {{ wrapped }}"',
    },
  })
  ansible.setup()
  n.command("edit " .. root .. "/site.yml")
  return root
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

t.describe("ansible K reads the project", function()
  Helpers.new_child()

  t.it("K on a variable lists its definitions and names the key that evaluates it", function()
    scratch()
    n.fn.cursor(5, 37)

    n.feed("K")

    t.matches(
      "^%*%*port%*%*\n`:Ansible evaluate` shows its value for a host%.\n\nDefinitions, the one that wins first:\n%- play vars  site.yml:3  80",
      float_text()
    )
  end)

  t.it("K on hosts lists the hosts the pattern matches in the inventory, read as text", function()
    scratch()
    n.fn.cursor(1, 12)

    n.feed("K")

    eq("**hosts: web:!mouse**\nMatches 1 host:\n- localhost", float_text())
  end)

  t.it("a playbook the jar writes for a query is no part of the project", function()
    local root = ansible.project({
      ["site.yml"] = { "- hosts: all", "  vars:", "    port: 80", "  tasks:", "    - debug: msg={{ port }}" },
      [".pantry-eval-4242-1.yml"] = { "- hosts: all", "  vars:", "    port: 81" },
    })
    ansible.setup()
    n.command("edit " .. root .. "/site.yml")
    n.fn.cursor(5, 22)

    n.feed("K")

    t.matches("play vars  site.yml:3  80", float_text())
    eq(nil, float_text():find("pantry-eval", 1, true))
  end)
end)
