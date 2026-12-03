local t = require("test.testutil")
local Git = require("pantry.sticky-context.read.git")
local Process = require("tests.helpers.git_process")
local leaks = require("tests.helpers.leaks")
local facts = require("tests.helpers.sticky_layers")("core.facts")
local wording = require("tests.helpers.sticky_layers")("present.wording")

local DAY = 86400
local TODAY = 2000 * DAY
local REVISION = ("a"):rep(40)
local REQUEST = { name = "sort.lua", dir = "/project/src", first = 1, last = 3 }
local TEXT = "local function sort()\n  return {}\nend\n"
local LIMITS = { commits = 5 }

local make_sut

t.describe("sticky-context git facts", function()
  leaks.fail_on_survivors()

  t.it("names the author of the last change even when it was months ago", function()
    local read = make_sut({
      log = function(command, options)
        if command[#command - 2] == "1,3:./sort.lua" and options.env.GIT_NO_LAZY_FETCH == "1" then
          return { code = 0, stdout = tostring(TODAY - 120 * DAY) .. "\0Stephen\n" }
        end
      end,
    })

    local shown = facts.choose(read() or {}, LIMITS)

    t.eq("4mo ago · Stephen", shown[1] and wording.of(shown[1]))
  end)
end)

make_sut = function(replies, request, text)
  local process = leaks.track(Process.new(vim.tbl_extend("keep", replies, {
    ["rev-parse"] = function()
      return { code = 0, stdout = REVISION .. "\n" }
    end,
    ["cat-file"] = function()
      return { code = 0, stdout = TEXT }
    end,
  })), "git process")
  local read = leaks.track(Git.new({
    run = process.run,
    clock = function()
      return TODAY
    end,
    text = function()
      return text or TEXT
    end,
  }), "git source")
  return function()
    local found
    read(request or REQUEST, function(answer)
      found = answer
    end)
    process.finish()
    return found
  end
end
