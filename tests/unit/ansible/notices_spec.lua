local t = require("test.testutil")
local notices = require("pantry.ansible.present.notices")
local eq = t.eq

local make_run = function(fields)
  return vim.tbl_extend("force", { id = 7, name = "site.yml", mode = "run", started = 1000 }, fields)
end

t.describe("ansible notices", function()
  t.it("a run that ends well says done, its exit and how long it took", function()
    local run = make_run({ result = "done", exit = 0, duration = 278 })

    local text, level = notices.ended(run)

    eq("ansible #7 site.yml done · exit 0  04:38", text)
    eq(vim.log.levels.INFO, level)
  end)

  t.it("a failed dry run warns and names its mode", function()
    local run = make_run({ mode = "check", result = "failed", exit = 2, duration = 61 })

    local text, level = notices.ended(run)

    eq("ansible #7 site.yml dry run failed · exit 2  01:01", text)
    eq(vim.log.levels.WARN, level)
  end)

  t.it("a stopped run says stopped", function()
    local run = make_run({ result = "stopped", exit = 99, duration = 5 })

    local text = notices.ended(run)

    eq("ansible #7 site.yml stopped  00:05", text)
  end)

  t.it("with the recap, the notice counts the hosts", function()
    local state = { summary = { ok = 2, failed = 1, unreachable = 0 } }
    local run = make_run({ result = "failed", exit = 2, duration = 278, state = state })

    local text = notices.ended(run)

    eq("ansible #7 site.yml failed  2 ok  1 failed  04:38", text)
  end)

  t.it("a run longer than an hour shows its hours", function()
    local run = make_run({ result = "done", exit = 0, duration = 3723 })

    local text = notices.ended(run)

    eq("ansible #7 site.yml done · exit 0  1:02:03", text)
  end)

  t.it("a run that waits for a password names itself and the key that shows it", function()
    local text = notices.waiting(make_run({}), "<leader>av")

    eq("ansible #7 site.yml waits for a password. <leader>av shows it.", text)
  end)

  t.it("a notice is cut to the width of the message line, so it never asks for Enter", function()
    local run = make_run({ name = "a-very-long-playbook-name.yml", result = "done", exit = 0, duration = 5 })

    local text = notices.fit(notices.ended(run), 30)

    eq("ansible #7 a-very-long-playbo…", text)
  end)

  t.it("each reason a file cannot run says what is missing", function()
    local messages = {
      notices.cannot_run("no_yamlect", "site.yml"),
      notices.cannot_run("not_ansible", "notes.yml"),
      notices.cannot_run("not_runnable", "common.yml"),
    }

    eq({
      "ansible: site.yml is not named Ansible. Turn on the yamlect jar so that it names Ansible files.",
      "ansible: yamlect did not name notes.yml an Ansible file.",
      "ansible: common.yml is not a playbook or a file of a role, so it cannot run alone.",
    }, messages)
  end)
end)
