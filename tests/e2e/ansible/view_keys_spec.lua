local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local floats = function()
  return n.exec_lua([[
    return #vim.tbl_filter(function(win)
      return vim.api.nvim_win_get_config(win).relative ~= ""
    end, vim.api.nvim_list_wins())
  ]])
end

local start = function(command, opts, files)
  local root = ansible.project(vim.tbl_extend("keep", files or {}, { ["site.yml"] = { "- hosts: all" } }))
  ansible.setup(vim.tbl_extend("keep", opts or {}, { command = command, keys = { ["<leader>av"] = "view" } }))
  n.command("edit " .. root .. "/site.yml")
  n.command("Ansible run")
  return root
end

local wait_output = function(text)
  ansible.wait_for(
    "return vim.iter(vim.api.nvim_list_bufs()):any(function(buf) return table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), '\\n'):find(arg, 1, true) ~= nil end)",
    text
  )
end

t.describe("ansible run view keys", function()
  Helpers.new_child()

  t.it("the view key hides the view from inside it", function()
    start({ "sh", "-c", "sleep 30" })
    Helpers.type_keys("<Bslash>av")

    Helpers.type_keys("<Bslash>av")

    eq(0, floats())
  end)

  t.it("a run that ends while you type in it keeps its output", function()
    start({ "sh", "-c", "read answer; echo got $answer" })
    n.command("Ansible view")
    Helpers.type_keys("i", "hi<CR>")
    wait_output("got hi")
    ansible.wait_notice("site.yml done")

    Helpers.type_keys("j")

    eq({ "nt", true }, { n.api.nvim_get_mode().mode, n.exec_lua("return vim.bo.buftype == 'terminal'") })
  end)

  t.it("a notice fits the message line, so it never asks for Enter", function()
    n.command("set columns=43")
    local root = ansible.project({ ["a-playbook-with-a-rather-long-name.yml"] = { "- hosts: all" } })
    ansible.setup({ command = { "true" } })
    n.command("edit " .. root .. "/a-playbook-with-a-rather-long-name.yml")

    n.command("Ansible run")

    ansible.wait_notice("ansible #1")
    eq(true, vim.fn.strdisplaywidth(ansible.notices()[1]) <= n.eval("v:echospace"))
  end)

  t.it("keys typed right after the launch stay in the file, and the prompt sends a notice", function()
    start({ "sh", "-c", "sleep 1; printf 'Deploy password: '; read x" })

    n.api.nvim_input("Gothe quick brown fox<Esc>")

    ansible.wait_notice("ansible #1 site.yml waits for a password")
    eq({ 0, "the quick brown fox" }, { floats(), n.fn.getline("$") })
  end)
end)
