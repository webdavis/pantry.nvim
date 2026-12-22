local t = require("test.testutil")
local events = require("pantry.ansible.core.events")
local header = require("pantry.ansible.present.header")
local text = require("pantry.ansible.present.text")
local eq = t.eq

local make_run = function(fields)
  return vim.tbl_extend("force", { id = 7, name = "site.yml", mode = "run", started = 1000 }, fields or {})
end

local live = function(list)
  local state = events.new()
  for _, event in ipairs(list) do
    state = events.fold(state, event)
  end
  return state
end

local at_task_12 = function(extra)
  local list = { { event = "play", name = "Configure Homelab", tasks = 40 } }
  for _ = 1, 11 do
    list[#list + 1] = { event = "task", id = "old", name = "Earlier", counted = true }
  end
  list[#list + 1] = { event = "task", id = "t", name = "security : Install fail2ban", counted = true }
  return vim.list_extend(list, extra)
end

local plain = function(run, now, width)
  return vim.tbl_map(text.plain, header.lines(run, now, width))
end

local groups = function(chunks)
  local found = {}
  for _, chunk in ipairs(chunks) do
    if chunk[2] and vim.trim(chunk[1]) ~= "" then
      found[#found + 1] = { vim.trim(chunk[1]), chunk[2] }
    end
  end
  return found
end

t.describe("ansible run view header", function()
  t.it("the title names the run and its mode", function()
    eq(
      { " Ansible · #7 site.yml ", " Ansible · #7 site.yml · dry run " },
      { header.title(make_run()), header.title(make_run({ mode = "check" })) }
    )
  end)

  t.it("the dry run label survives a long playbook name", function()
    local run = make_run({ mode = "check", name = "deploy-the-whole-homelab-with-every-role.yml" })

    eq(" Ansible · #7 deploy-the-who… · dry run ", header.title(run, 40))
  end)

  t.it("a run that just started says starting, with its time on the right", function()
    eq({ "starting                      02:14", "Waiting for the first task" }, plain(make_run(), 1134, 35))
  end)

  t.it("an ended run keeps its own time and says how it ended, in the colour of the end", function()
    local run = make_run({ mode = "check", result = "failed", exit = 2, duration = 61 })

    local lines = header.lines(run, 5000, 30)

    eq("failed · exit 2          01:01", text.plain(lines[1]))
    eq({ { "failed · exit 2", "PantryAnsibleFailed" }, { "01:01", "PantryAnsibleDim" } }, groups(lines[1]))
  end)

  t.it("a run being stopped says stopping, and one that waits for a password says input needed", function()
    eq({
      "stopping       00:01",
      "input needed   00:01",
      "Waiting for a password",
    }, {
      plain(make_run({ stopping = true }), 1001, 20)[1],
      plain(make_run({ waiting = true }), 1001, 20)[1],
      plain(make_run({ waiting = true }), 1001, 30)[2],
    })
  end)

  t.it(
    "a live run shows its play, then task n of m and only the counts of that task's hosts that are not zero",
    function()
      local list = at_task_12({
        { event = "running", task = "t", host = "bob" },
        { event = "running", task = "t", host = "mouse" },
        { event = "result", task = "t", host = "mouse", status = "changed" },
      })

      local lines = header.lines(make_run({ state = live(list) }), 1134, 70)

      eq({
        "running  ·  Configure Homelab                                    02:14",
        "12/40  security : Install fail2ban                1 running  1 changed",
      }, vim.tbl_map(text.plain, lines))
      eq(
        { { "1 running", "PantryAnsibleRunning" }, { "1 changed", "PantryAnsibleChanged" } },
        vim.list_slice(groups(lines[2]), 3)
      )
    end
  )

  t.it("a host that failed in an earlier task shows on the first line, apart from the task's counts", function()
    local list = {
      { event = "task", id = "a", name = "Install", counted = true },
      { event = "result", task = "a", host = "bob", status = "failed" },
      { event = "task", id = "b", name = "Copy", counted = true },
    }

    local lines = plain(make_run({ state = live(list) }), 1001, 50)

    eq({ "running  ·  1 host failed                    00:01", "task 2  Copy" }, lines)
  end)

  t.it("a narrow header clips the task before it drops the counts", function()
    local list = at_task_12({ { event = "running", task = "t", host = "bob" } })

    eq("12/40  security : Instal…  1 running", plain(make_run({ state = live(list) }), 1134, 36)[2])
  end)

  t.it("a task past the plan shows its number only, and a task outside the count shows its name only", function()
    local past = live({ { event = "play", tasks = 1 }, { event = "task", id = "a", name = "One", counted = true } })
    past = events.fold(past, { event = "task", id = "b", name = "Included", counted = true })
    local facts = live({ { event = "task", id = "a", name = "Gathering Facts", counted = false } })

    eq({ "task 2  Included", "Gathering Facts" }, {
      plain(make_run({ state = past }), 1001, 60)[2],
      plain(make_run({ state = facts }), 1001, 60)[2],
    })
  end)

  t.it("without the callback the header says running, then terminal only", function()
    eq({ "running   00:01", "Terminal only" }, plain(make_run({ terminal_only = true }), 1001, 15))
  end)

  t.it("the recap keeps the failing host and task in sight after later tasks", function()
    local recap = live({
      { event = "task", id = "a", name = "Reload web", counted = true },
      { event = "result", task = "a", host = "beta", status = "failed" },
      { event = "task", id = "b", name = "Later", counted = true },
      {
        event = "stats",
        hosts = { beta = { failures = 1, unreachable = 0 }, alpha = { failures = 0, unreachable = 0 } },
      },
    })
    local ended = { result = "failed", exit = 2, duration = 5 }

    local lines = header.lines(make_run(vim.tbl_extend("force", ended, { state = recap })), 2000, 50)

    eq("beta  ·  Reload web                 1 ok  1 failed", text.plain(lines[2]))
    eq({ "beta", "PantryAnsibleFailed" }, lines[2][1])
    eq(
      "beta  ·  Relo…  1 ok  1 failed",
      text.plain(header.lines(make_run(vim.tbl_extend("force", ended, { state = recap })), 2000, 30)[2])
    )
    eq(
      "No recap",
      plain(make_run(vim.tbl_extend("force", ended, { state = live({ { event = "start" } }) })), 2000, 50)[2]
    )
  end)

  t.it("successful hosts fit by name or collapse to the first and a count", function()
    local hosts = { alpha = { failures = 0, unreachable = 0 } }
    local summary = function()
      local state = live({ { event = "stats", hosts = hosts } })
      return plain(make_run({ result = "done", state = state }), 1000, 39)[2]
    end

    eq("alpha                              1 ok", summary())
    hosts.beta, hosts.gamma = hosts.alpha, hosts.alpha
    eq("alpha, beta, gamma                 3 ok", summary())
    for i = 4, 40 do
      hosts["web" .. i] = hosts.alpha
    end
    eq("alpha +39                         40 ok", summary())
  end)

  t.it("the short footer fits both panes on a phone and identifies the destination", function()
    eq(" Tab runs   ? keys   q hide ", text.plain(header.legend(39, "output")))
    eq(" j/k pick   Tab output   ? keys   q hide ", text.plain(header.legend(41, "list")))
    eq(" Tab output   ? back   q hide ", text.plain(header.legend(39, "list", true)))
  end)
end)
