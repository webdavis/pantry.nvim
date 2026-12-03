local t = require("test.testutil")
local repo = require("pantry.clipboard.repo")
local eq = t.eq

local fake_system = function(result)
  local calls = {}
  return calls,
    function(cmd, opts)
      table.insert(calls, { cmd = cmd, cwd = opts.cwd, stdin = opts.stdin })
      return {
        wait = function()
          return result
        end,
      }
    end
end

t.describe("clipboard repo", function()
  t.it("git runs beside the file, with its arguments as a list, and gives back what it printed", function()
    local calls, system = fake_system({ code = 0, stdout = "abc123\n" })

    local printed = repo.git("/work/app/lua/a.lua", { "rev-parse", "HEAD" }, "typed", system)

    eq("abc123", printed)
    eq({ { cmd = { "git", "rev-parse", "HEAD" }, cwd = "/work/app/lua", stdin = "typed" } }, calls)
  end)

  t.it("a git command that fails gives nothing", function()
    local _, system = fake_system({ code = 128, stdout = "", stderr = "fatal: not a git repository" })

    eq(nil, repo.git("/work/app/lua/a.lua", { "rev-parse", "HEAD" }, nil, system))
  end)

  t.it("a git command that times out returns a specific reason", function()
    local system = function()
      return {
        wait = function(_, timeout)
          local bounded = type(timeout) == "number" and timeout > 0 and timeout <= 1000
          return { code = bounded and 124 or 0, stdout = "late" }
        end,
      }
    end

    local result, reason = repo.git("/work/app/lua/a.lua", { "rev-parse", "HEAD" }, nil, system)

    eq({ nil, "git command timed out" }, { result, reason })
  end)

  t.it("a git that cannot start gives nothing instead of an error", function()
    local missing = function()
      error("ENOENT: no such file or directory")
    end

    eq(nil, repo.git("/work/app/lua/a.lua", { "rev-parse", "HEAD" }, nil, missing))
  end)

  t.it("a buffer with no file runs no git command", function()
    local calls, system = fake_system({ code = 0, stdout = "abc123\n" })

    eq(nil, repo.git("", { "rev-parse", "HEAD" }, nil, system))
    eq({}, calls)
  end)
end)
