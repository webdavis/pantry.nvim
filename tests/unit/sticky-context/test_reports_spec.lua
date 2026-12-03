local t = require("test.testutil")

local BLOCK = { name = "test_count", language = "python", file = "/project/test_count.py", line = 1, column = 0 }
local make_sut

t.describe("sticky-context report scans", function()
  t.it("closes the current report and leaves the next one unread when cleared", function()
    local reports, timer, disk = make_sut({ "last.json", "older.json" })
    reports.get(1, BLOCK, 1, 1)
    timer.advance(80)

    reports.clear()
    disk.finish_read()

    t.eq({ "/project/.pwe/last.json" }, disk.opened)
    t.eq({}, disk.handles)
  end)

  t.it("cancels target discovery when its report request is cleared", function()
    local running = false
    local reports, timer, disk = make_sut({ "junit.xml" }, function()
      running = true
      return function()
        running = false
      end
    end)
    local block = { name = "test_count", language = "rust", file = "/project/src/lib.rs", line = 1, column = 0 }
    reports.get(1, block, 1, 1)
    timer.advance(80)
    disk.finish_read([[<testcase classname="calculator" name="test_count"/>]])
    t.eq(true, running)

    reports.clear()

    t.eq(false, running)
  end)
end)

make_sut = function(names, nextest)
  local timer = require("tests.helpers.idle_timer").new()
  local disk = require("tests.helpers.report_fs")(names)
  local files = require("pantry.sticky-context.read.report_files").new({
    fs = disk.fs,
    schedule = function(callback)
      callback()
    end,
    readers = {
      json = require("pantry.sticky-context.read.ctrf").new({ decode = vim.json.decode }),
      xml = require("pantry.sticky-context.read.junit").new({ char = vim.fn.nr2char }),
    },
  })
  local reports = require("pantry.sticky-context.read.test_reports").new({
    files = files,
    idle = require("pantry.sticky-context.read.idle").new,
    defer = timer.defer,
    nextest = nextest,
    project = function()
      return "/project"
    end,
    relative = vim.fs.relpath,
    changed = function() end,
  })
  return reports, timer, disk
end
