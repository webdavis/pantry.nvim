local t = require("test.testutil")
local git_health = require("pantry.git_health")
local eq = t.eq

local make_sut = function(git_installed)
  local lines = {}
  local record = function(kind)
    return function(message)
      lines[#lines + 1] = kind .. ": " .. message
    end
  end
  local report = git_health.new({
    health = { start = record("start"), ok = record("ok"), info = record("info"), warn = record("warn") },
    executable = function(name)
      return (name == "git" and git_installed) and 1 or 0
    end,
  })
  return report, lines
end

t.describe("git health", function()
  t.it("reports the jar on and git installed", function()
    local report, lines = make_sut(true)

    report("demo", true, "Demo loses its git facts.")

    eq({ "start: demo", "ok: demo is on", "ok: git is installed" }, lines)
  end)

  t.it("warns what stops working when git is not installed", function()
    local report, lines = make_sut(false)

    report("demo", true, "Demo loses its git facts.")

    eq({ "start: demo", "ok: demo is on", "warn: git is not installed. Demo loses its git facts." }, lines)
  end)

  t.it("reports a jar on without checking git when nothing it does needs git", function()
    local report, lines = make_sut(false)

    report("demo", true, nil)

    eq({ "start: demo", "ok: demo is on" }, lines)
  end)

  t.it("reports a jar that is off without checking git", function()
    local report, lines = make_sut(false)

    report("demo", false, "Demo loses its git facts.")

    eq({ "start: demo", "ok: demo is set up and off" }, lines)
  end)
end)
