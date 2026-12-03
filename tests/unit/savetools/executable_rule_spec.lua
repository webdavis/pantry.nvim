local t = require("test.testutil")
local decide = require("pantry.savetools.executable_rule")

local folder_with = function(facts)
  facts = facts or {}
  return {
    on_path = function()
      return facts.on_path or {}
    end,
    other_scripts = function()
      return facts.executable or 0, facts.plain or 0
    end,
  }
end

local no_lists = { always = {}, never = {} }

t.describe("savetools executable rule", function()
  t.it("makes a script executable in a folder named in always", function()
    local decision = decide("/work/bin/deploy", { always = { "bin" } }, folder_with())

    t.eq({ make = true, reason = "bin is in executable.always" }, decision)
  end)

  t.it("matches a bare name against the script's own folder only", function()
    local decision = decide("/work/bin/tools/deploy", { always = { "bin" } }, folder_with({ plain = 1 }))

    t.eq({}, decision)
  end)

  t.it("matches a path in always against that folder", function()
    local decision = decide("/work/project/deploy", { always = { "/work/project" } }, folder_with())

    t.eq(true, decision.make)
  end)

  t.it("matches a glob in always against the folders below it", function()
    local decision = decide("/work/project/tools/deep/deploy", { always = { "/work/project/**" } }, folder_with())

    t.eq(true, decision.make)
  end)

  t.it("leaves a script alone in a folder named in never, whatever else says yes", function()
    local rules = { always = { "hooks" }, never = { "hooks" } }

    local decision = decide("/work/hooks/deploy", rules, folder_with({ on_path = { "/work/hooks" }, executable = 3 }))

    t.eq({}, decision)
  end)

  t.it("makes a script executable in a folder on PATH", function()
    local decision = decide("/work/mine/deploy", no_lists, folder_with({ on_path = { "/usr/bin", "/work/mine" } }))

    t.eq({ make = true, reason = "mine is on your PATH" }, decision)
  end)

  t.it("makes a script executable when every other script in its folder is", function()
    local decision = decide("/work/tools/deploy", no_lists, folder_with({ executable = 2 }))

    t.eq({ make = true, reason = "every other script in tools is" }, decision)
  end)

  t.it("leaves a script alone when the other scripts are mixed", function()
    local decision = decide("/work/tools/deploy", no_lists, folder_with({ executable = 2, plain = 1 }))

    t.eq({}, decision)
  end)

  t.it("leaves a script alone when no other script is executable", function()
    local decision = decide("/work/tools/deploy", no_lists, folder_with({ plain = 2 }))

    t.eq({}, decision)
  end)

  t.it("says why it leaves the first script in a folder alone", function()
    local decision = decide("/work/tools/deploy", no_lists, folder_with())

    t.eq({ reason = "tools has no other script to go by" }, decision)
  end)

  t.it("names the always list before PATH", function()
    local decision = decide("/work/bin/deploy", { always = { "bin" } }, folder_with({ on_path = { "/work/bin" } }))

    t.eq("bin is in executable.always", decision.reason)
  end)
end)
