local t = require("test.testutil")
local badge = require("pantry.ansible.results.present.badge")
local results = require("pantry.ansible.results.core.results")
local text = require("pantry.ansible.present.text")
local eq = t.eq

local host = function(status, duration, fields)
  return vim.tbl_extend("force", { status = status, duration = duration }, fields or {})
end

local run_of = function(tasks, fields)
  return vim.tbl_extend("force", { state = { tasks = tasks } }, fields or {})
end

local install = {
  name = "Install fail2ban",
  path = "/lab/roles/security/tasks/fail2ban.yml",
  line = 2,
  hosts = { bob = host("failed", 72.4), mouse = host("changed", 61), yoshimo = host("ok", 1) },
}

local entry_of = function(run)
  return results.collect(run)["/lab/roles/security/tasks/fail2ban.yml"][2]
end

t.describe("ansible result badges", function()
  t.it("a task's badge counts the hosts of each outcome and shows the slowest host's time", function()
    local entry = entry_of(run_of({ a = install }))

    eq("failed 1 · changed 1 · ok 1  72s", badge.wide(entry, false))
  end)

  t.it("the short form uses one mark per outcome", function()
    local entry = entry_of(run_of({ a = install }))

    eq("!1 +1 =1 72s", badge.compact(entry))
  end)

  t.it("a dry run says would change", function()
    local entry = entry_of(run_of({ a = install }))

    eq("failed 1 · would change 1 · ok 1  72s", badge.wide(entry, true))
  end)

  t.it("the badge takes the words when they fit, the marks when only they fit, and nothing otherwise", function()
    local entry = entry_of(run_of({ a = install }))

    eq(
      { "failed 1 · changed 1 · ok 1  72s", "!1 +1 =1 72s", nil },
      { text.plain(badge.fit(entry, false, 40)), text.plain(badge.fit(entry, false, 20)), badge.fit(entry, false, 8) }
    )
  end)

  t.it("each count is in the colour of its outcome, and the time is dim", function()
    local fitted = badge.fit(entry_of(run_of({ a = install })), true, 60)

    eq({
      { "failed 1", "PantryAnsibleFailed" },
      { "would change 1", "PantryAnsibleChanged" },
      { "ok 1", "PantryAnsibleOk" },
      { "  72s", "PantryAnsibleDim" },
    }, { fitted[1], fitted[3], fitted[5], fitted[6] })
  end)

  t.it("an ignored failure is not counted as a failure", function()
    local task = vim.tbl_extend("force", install, { hosts = { bob = host("failed", 2, { ignored = true }) } })

    eq("ignored 1  2s", badge.wide(entry_of(run_of({ a = task })), false))
  end)

  t.it("a host still running when the run stopped has no result", function()
    local task = vim.tbl_extend("force", install, { hosts = { bob = host("running") } })

    eq({}, results.collect(run_of({ a = task })))
  end)

  t.it("a task in a file the jar wrote for the run maps back to its source line", function()
    local task = vim.tbl_extend("force", install, { path = "/lab/.pantry-task-1.yml", line = 7 })
    local run = run_of({ a = task }, {
      files = { ["/lab/.pantry-task-1.yml"] = {} },
      remap = { { temp = "/lab/.pantry-task-1.yml", from = 6, count = 3, source = "/lab/site.yml", line = 20 } },
    })

    eq({ "/lab/site.yml" }, vim.tbl_keys(results.collect(run)))
    eq(21, results.collect(run)["/lab/site.yml"][21].line)
  end)

  t.it("a task of a file the jar wrote that maps to no source gets no badge", function()
    local task = vim.tbl_extend("force", install, { path = "/lab/.pantry-task-1.yml", line = 2 })

    eq({}, results.collect(run_of({ a = task }, { files = { ["/lab/.pantry-task-1.yml"] = {} } })))
  end)

  t.it("failures list each failed or unreachable host at its source line", function()
    local found = results.collect(run_of({ a = install }))

    eq({ { path = install.path, line = 2, host = "bob" } }, results.failures(found))
  end)
end)
