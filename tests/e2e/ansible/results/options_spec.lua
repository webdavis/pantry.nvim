local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local PLAYBOOK = ansible.playbook({
  "- name: Web",
  "  debug:",
  "    msg: web",
  "  tags: [web]",
  "- name: Database",
  "  debug:",
  "    msg: db",
  "  tags: [db]",
})

local float_lines = function()
  return n.exec_lua([[
    local win = vim.api.nvim_get_current_win()
    if vim.api.nvim_win_get_config(win).relative == "" then
      return false
    end
    return vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)
  ]])
end

local ran_tasks = function()
  return n.exec_lua([[
    local names = {}
    for _, task in pairs(_G.ansible_last_run.state.tasks) do
      names[#names + 1] = task.name
    end
    table.sort(names)
    return names
  ]])
end

local open = function(command)
  local root = ansible.project({ ["site.yml"] = PLAYBOOK })
  n.exec_lua([[os.remove(vim.fs.joinpath(vim.fn.stdpath("state"), "pantry", "ansible-options.json"))]])
  ansible.setup({ command = command, trusted_folders = { root } })
  n.exec_lua([[
    require("pantry.ansible.run").runner.listen({ finished = function(run) _G.ansible_last_run = run end })
  ]])
  n.command("edit " .. root .. "/site.yml")
  n.command("Ansible options")
  return root
end

t.describe("ansible options", function()
  Helpers.new_child()

  t.it("the options screen shows each choice with its key", function()
    open()

    eq({
      "  Run options   site.yml",
      "  Whole playbook",
      "",
      "> h Hosts       the play's hosts",
      "  t Tags        all",
      "  e Extra vars  none",
      "  v Verbosity   normal",
      "  d Dry run     off",
      "",
      "  j/k select   Enter edit   R run   q cancel",
    }, float_lines())
  end)

  t.it("tags chosen on the screen narrow the run that R starts", function()
    local command = ansible.needs_ansible()
    open(command)

    Helpers.type_keys("t", "web<CR>", "R")

    ansible.wait_notice("ansible #1 site.yml done")
    eq({ "Web" }, ran_tasks())
  end)

  t.it("dry run on the screen makes R a dry run", function()
    local command = ansible.needs_ansible()
    open(command)

    Helpers.type_keys("d")
    eq("> d Dry run     on · --check --diff, predicts changes only", float_lines()[8])
    Helpers.type_keys("R")

    ansible.wait_notice("ansible #1 site.yml dry run done")
  end)

  t.it("the host field lists the inventory's hosts and Enter uses the marked ones", function()
    local command = ansible.needs_ansible()
    open(command)

    Helpers.type_keys("h")
    n.exec_lua([[vim.wait(60000, function()
      return vim.api.nvim_buf_get_lines(0, 2, 3, false)[1]:find("localhost") ~= nil
    end, 50)]])
    eq("> [ ] localhost     local", float_lines()[3])
    Helpers.type_keys("<Space>")
    eq("  Hosts   site.yml   1 of 1 selected", float_lines()[1])
    Helpers.type_keys("<CR>")

    eq("> h Hosts       localhost", float_lines()[4])
  end)

  t.it("an extra vars file that does not exist keeps the screen open and starts nothing", function()
    open()

    Helpers.type_keys("e", "@missing.yml<CR>", "R")

    eq("> e Extra vars  @missing.yml", float_lines()[6])
    eq({ "ansible: the extra vars file missing.yml does not exist." }, ansible.notices())
  end)

  t.it("turning the jar off closes the screen, so it starts nothing", function()
    open()
    n.exec_lua([[require("pantry.ansible.run").runner.listen({ started = function() _G.started = true end })]])

    n.exec_lua([[require("pantry.ansible").disable()]])

    eq(false, float_lines())
    Helpers.type_keys("R")
    eq(vim.NIL, n.exec_lua("return _G.started"))
  end)

  t.it("q closes the screen and starts nothing", function()
    open()

    Helpers.type_keys("q")

    eq({ false, {} }, { float_lines(), ansible.notices() })
  end)

  t.it("run last repeats a run with the choices it had", function()
    local command = ansible.needs_ansible()
    open(command)
    Helpers.type_keys("t", "web<CR>", "R")
    ansible.wait_notice("ansible #1 site.yml done")

    n.command("Ansible run-last")

    ansible.wait_notice("ansible #2 site.yml done")
    eq({ "Web" }, ran_tasks())
  end)

  t.it("run last does not repeat a typed extra var value", function()
    local command = ansible.needs_ansible()
    open(command)
    Helpers.type_keys("e", "token=s3cret<CR>", "R")
    ansible.wait_notice("ansible #1 site.yml done")

    n.command("Ansible run-last")

    eq("ansible: site.yml ran with choices that are gone. Use the options screen.", ansible.notices()[2])
  end)

  t.it("run last after a restart does not repeat a narrowed run as a whole playbook", function()
    local root = ansible.project({ ["site.yml"] = PLAYBOOK })
    local runs = vim.fs.joinpath(n.fn.stdpath("state"), "pantry", "ansible-runs.json")
    n.fn.mkdir(vim.fs.dirname(runs), "p")
    local record = { id = 1, root = root, kind = "playbook", path = root .. "/site.yml", name = "site.yml" }
    record = vim.tbl_extend("force", record, { mode = "run", started = 1, result = "done", narrowed = true })
    n.fn.writefile({ vim.json.encode({ record }) }, runs)
    n.exec_lua([[
      _G.notices = {}
      vim.notify = function(message)
        table.insert(_G.notices, { message })
      end
      require("pantry").setup({ yamlect = {}, ansible = { command = { "false" } } })
    ]])
    n.command("edit " .. root .. "/site.yml")

    n.command("Ansible run-last")

    eq({ "ansible: site.yml ran with choices that are gone. Use the options screen." }, ansible.notices())
  end)

  t.it("the options screen is laid out again when the editor changes size", function()
    open()
    n.command("set columns=36")
    local resized = { float_lines(), n.api.nvim_win_get_width(0) }

    Helpers.type_keys("q")
    n.command("Ansible options")

    eq({ float_lines(), n.api.nvim_win_get_width(0) }, resized)
  end)
end)
