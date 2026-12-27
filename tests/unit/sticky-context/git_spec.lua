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
local HISTORY = { history = true }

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

    local shown = facts.choose(read() or {}, LIMITS, TODAY, HISTORY)

    t.eq("4mo ago · Stephen", shown[1] and wording.of(shown[1]))
  end)

  t.it("counts 90 days of changes but warns at the 30-day limit", function()
    local history = {}
    for _, age in ipairs({ 2, 7, 15, 22, 30, 31, 90, 91 }) do
      history[#history + 1] = tostring(TODAY - age * DAY) .. "\0Stephen\n"
    end
    local read = make_sut({
      log = function()
        return { code = 0, stdout = table.concat(history) }
      end,
    })

    local found = read()
    local warnings = facts.choose(found or {}, LIMITS, TODAY, HISTORY)
    local calm = facts.choose(found or {}, { commits = 6 }, TODAY, HISTORY)

    t.eq("7 commits/90d · 5 in 30d", warnings[1] and wording.of(warnings[1]))
    t.eq("warn", warnings[1].trouble)
    t.eq("7 commits/90d", calm[2] and wording.of(calm[2]))
    t.eq(nil, calm[2].trouble)
  end)

  t.it("counts only edits inside the function and follows its committed lines", function()
    local committed = table.concat({
      "local function sort()",
      "  local discarded = false",
      "  local preserved = true",
      "  return {}",
      "end",
      "",
    }, "\n")
    local edited = table.concat({
      "-- outside",
      "local function sort()",
      "  local preserved = true",
      "  preserved = not preserved",
      "  assert(preserved)",
      "  return {}",
      "end",
      "",
    }, "\n")
    local read = make_sut({
      ["cat-file"] = function()
        return { code = 0, stdout = committed }
      end,
      log = function(command)
        if command[#command - 2] == "1,5:./sort.lua" then
          return { code = 0, stdout = tostring(TODAY - 3 * DAY) .. "\0Stephen\n" }
        end
      end,
    }, { name = "sort.lua", dir = "/project/src", first = 2, last = 7 }, edited)

    local shown = facts.choose(read() or {}, LIMITS, TODAY, HISTORY)

    t.eq("+2 −1 uncommitted", shown[1] and wording.of(shown[1]))
    t.eq("3d ago · Stephen", shown[2] and wording.of(shown[2]))
  end)

  t.it("leaves Git facts out for a file outside a repository", function()
    local read = make_sut({
      ["rev-parse"] = function()
        return { code = 128 }
      end,
    })

    local found = read()

    t.eq(nil, found)
  end)

  t.it("counts a newly staged function without inventing history", function()
    local read = make_sut({
      ["cat-file"] = function()
        return { code = 128 }
      end,
      diff = function()
        return { code = 0, stdout = "sort.lua\0" }
      end,
    })

    local shown = facts.choose(read() or {}, LIMITS)

    t.eq(1, #shown)
    t.eq("uncommitted", shown[1].name)
    t.eq({ added = 3, removed = 0 }, shown[1].value)
  end)

  t.it("does not charge a deletion above a renamed function to that function", function()
    local committed = "-- credit belongs outside\n" .. TEXT
    local edited = "local function rename()\n  return {}\nend\n"
    local read = make_sut({
      ["cat-file"] = function()
        return { code = 0, stdout = committed }
      end,
      log = function(command)
        local range = command[#command - 2]
        local author = range == "2,4:./sort.lua" and "Stephen" or "Outside author"
        return { code = 0, stdout = tostring(TODAY - 3 * DAY) .. "\0" .. author .. "\n" }
      end,
    }, REQUEST, edited)

    local shown = facts.choose(read() or {}, LIMITS, TODAY, HISTORY)

    t.eq("3d ago · Stephen", shown[1] and wording.of(shown[1]))
    t.eq("commits", shown[2].name)
  end)

  t.it("ages the same cached history and expires changes as the clock advances", function()
    local history = {}
    for _, age in ipairs({ 3, 7, 14, 21, 30, 90 }) do
      history[#history + 1] = tostring(TODAY - age * DAY) .. "\0Stephen\n"
    end
    local read = make_sut({
      log = function()
        return { code = 0, stdout = table.concat(history) }
      end,
    })
    local cached = read()

    local earlier = facts.choose(cached, LIMITS, TODAY, HISTORY)
    local later = facts.choose(cached, LIMITS, TODAY + DAY, HISTORY)

    t.eq("warn", earlier[1].trouble)
    t.eq("4d ago · Stephen", wording.of(later[1]))
    t.eq("5 commits/90d", wording.of(later[2]))
    t.eq(nil, later[2].trouble)
  end)

  t.it("does not count a stripped UTF-8 BOM as a line edit", function()
    local read = make_sut({
      ["cat-file"] = function()
        return { code = 0, stdout = "\239\187\191" .. TEXT }
      end,
      log = function()
        return { code = 0, stdout = tostring(TODAY - 120 * DAY) .. "\0Stephen\n" }
      end,
    })

    local shown = facts.choose(read() or {}, LIMITS, TODAY, HISTORY)

    t.eq(1, #shown)
    t.eq("4mo ago · Stephen", wording.of(shown[1]))
  end)
end)

make_sut = function(replies, request, text)
  local process = leaks.track(
    Process.new(vim.tbl_extend("keep", replies, {
      ["rev-parse"] = function()
        return { code = 0, stdout = REVISION .. "\n" }
      end,
      ["cat-file"] = function()
        return { code = 0, stdout = TEXT }
      end,
    })),
    "git process"
  )
  local read = leaks.track(
    Git.new({
      run = process.run,
      diff = function(committed, current)
        return vim.text.diff(committed, current, { result_type = "indices" })
      end,
      find_function = function(source, _, ...)
        return require("pantry.blocks").find_function(source, "lua", ...)
      end,
      text = function()
        return text or TEXT
      end,
    }),
    "git source"
  )
  return function()
    local found
    read(request or REQUEST, function(answer)
      found = answer
    end)
    process.finish()
    return found
  end
end
