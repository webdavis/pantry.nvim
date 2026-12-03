local t = require("test.testutil")
local Fs = require("pantry.sticky-context.read.coverage_fs")
local Fake = require("tests.helpers.coverage_uv")

local make_sut

t.describe("sticky-context coverage discovery", function()
  t.it("detects the lost event even after another file discovers the new coverage report", function()
    local report = "/project/.pwe/lcov.info"
    local fs, disk, changes =
      make_sut({ ["/project/.git"] = "directory", ["/project/.pwe"] = "directory", [report] = "file" })
    fs.find("/project/src/file.lua", function() end)

    disk.replace_without_event(report)
    fs.find("/project/src/other.lua", function() end)
    fs.check()

    t.eq({ "changed" }, changes)
  end)

  t.it("checks again when an idle refresh overlaps a slow coverage stat", function()
    local report = "/project/.pwe/lcov.info"
    local fs, disk, changes =
      make_sut({ ["/project/.git"] = "directory", ["/project/.pwe"] = "directory", [report] = "file" })
    fs.find("/project/src/file.lua", function() end)
    disk.hold_next_stat(report)
    fs.check()

    disk.replace_without_event(report)
    fs.check()
    disk.finish_stat()

    t.eq({ "changed" }, changes)
  end)

  t.it("notices the first coverage report in a project", function()
    local fs, disk, changes = make_sut({ ["/project/.git"] = "directory", ["/project/.pwe"] = "directory" })
    fs.find("/project/src/file.lua", function() end)

    disk.write("/project/.pwe/lcov.info")

    t.eq({ "changed" }, changes)
  end)

  t.it("notices the first report above the source folder without Git", function()
    local fs, disk, changes = make_sut({ ["/project/coverage"] = "directory" })
    fs.find("/project/src/main.py", function() end)

    disk.write("/project/coverage/lcov.info")

    t.eq({ "changed" }, changes)
  end)

  t.it("watches the new report folder after the old folder is moved away", function()
    local fs, disk, changes = make_sut({
      ["/project/.git"] = "directory",
      ["/project/coverage"] = "directory",
      ["/project/coverage/lcov.info"] = "file",
    })
    local scan = function()
      fs.find("/project/src/main.py", function() end)
    end
    scan()

    disk.move_away("/project/coverage")
    disk.mkdir("/project/coverage")
    scan()
    disk.write("/project/coverage/lcov.info")

    t.eq({ "changed", "changed", "changed" }, changes)
  end)

  t.it("releases its directory watches when closed", function()
    local fs, disk = make_sut({ ["/project/.git"] = "directory", ["/project/coverage"] = "directory" })
    fs.find("/project/src/main.py", function() end)

    fs.close()

    t.eq(false, disk.watching())
  end)
end)

make_sut = function(paths)
  local disk, changes = Fake.new(paths), {}
  local fs = Fs.new({
    uv = disk.uv,
    fs = vim.fs,
    schedule = function(callback)
      return callback
    end,
    defer = function(callback)
      callback()
      return function() end
    end,
    changed = function()
      changes[#changes + 1] = "changed"
    end,
  })
  return fs, disk, changes
end
