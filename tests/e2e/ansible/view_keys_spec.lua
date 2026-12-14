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

local output = function()
  return n.exec_lua([[
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      local config = vim.api.nvim_win_get_config(win)
      local buf = vim.api.nvim_win_get_buf(win)
      if config.relative ~= "" and config.focusable and vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1]:find("active") == nil then
        return vim.tbl_filter(function(line) return line ~= "" end, vim.api.nvim_buf_get_lines(buf, 0, -1, false))[1]
      end
    end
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

  t.it("a mouse click on a row of the list shows that run's output", function()
    local root = ansible.project({ ["a.yml"] = { "- hosts: all" }, ["b.yml"] = { "- hosts: all" } })
    ansible.setup({ command = { "sh", "-c", "echo output of ${0##*/}; sleep 30" } })
    for _, name in ipairs({ "a.yml", "b.yml" }) do
      n.command("edit " .. root .. "/" .. name)
      n.command("Ansible run")
    end
    wait_output("output of a.yml")
    n.command("Ansible runs")
    local list = n.exec_lua("return vim.api.nvim_win_get_position(0)")

    n.api.nvim_input_mouse("left", "press", "", 0, list[1] + 2, list[2] + 2)
    n.api.nvim_input_mouse("left", "release", "", 0, list[1] + 2, list[2] + 2)

    eq("output of a.yml", output())
  end)

  t.it("picking a run without output after one with output says that no output is kept", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all" } })
    local opts = { command = { "sh", "-c", "echo live; sleep 30" } }
    ansible.setup(opts)
    n.exec_lua(
      [[
      local folder = vim.fs.joinpath(vim.fn.stdpath("state"), "pantry")
      vim.fn.mkdir(folder, "p")
      vim.fn.writefile({ vim.json.encode({ ... }) }, vim.fs.joinpath(folder, "ansible-runs.json"))
    ]],
      {
        id = 9,
        root = root,
        kind = "playbook",
        path = root .. "/old.yml",
        name = "old.yml",
        mode = "run",
        started = 1,
        result = "done",
      }
    )
    n.exec_lua("require('pantry.ansible').disable(); require('pantry.ansible').setup(...)", opts)
    n.command("edit " .. root .. "/site.yml")
    n.command("Ansible run")
    wait_output("live")
    n.command("Ansible runs")

    Helpers.type_keys("j", "k", "j")

    eq("  No output is kept for this run.", output())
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
    local typed = vim.fn.tempname()
    start({ "sh", "-c", ("until [ -e %s ]; do sleep 0.05; done; printf 'Deploy password: '; read x"):format(typed) })

    n.api.nvim_input("Gothe quick brown fox<Esc>")
    n.poke_eventloop()
    vim.fn.writefile({}, typed)

    ansible.wait_notice("ansible #1 site.yml waits for a password")
    eq({ 0, "the quick brown fox" }, { floats(), n.fn.getline("$") })
  end)

  t.it("a new tab from the list keeps your tab", function()
    start({ "sh", "-c", "sleep 30" })
    n.command("Ansible runs")

    n.command("tabnew")

    eq(2, n.fn.tabpagenr("$"))
  end)

  t.it("r on a run that is still going starts nothing", function()
    start({ "sh", "-c", "sleep 30" })
    n.command("Ansible runs")

    Helpers.type_keys("r")

    eq({ "ansible: #1 site.yml is still going." }, ansible.notices())
  end)

  t.it("a second setup keeps a run that is going", function()
    start({ "sh", "-c", "sleep 30" })

    n.exec_lua("require('pantry.ansible').setup(...)", { command = { "sh", "-c", "sleep 30" } })

    eq({ {}, "ansible #1 site.yml  running" }, {
      ansible.notices(),
      (n.exec_lua("return require('pantry.ansible').status()"):gsub("starting", "running")),
    })
  end)
end)
