local t = require("test.testutil")
local Files = require("tests.helpers.coverage_files")
local wording = require("pantry.sticky-context.present.wording")

local make_sut

local FILE = "/project/src/main.js"
local REPORT = "/project/coverage/lcov.info"
local SOURCE = "const setup = 1;\nfunction run() {\n  log();\n  stop();\n}\n"

t.describe("sticky-context coverage reader", function()
  t.it("uses the tested source after an edit above the function is saved", function()
    local read, files = make_sut()
    files.write(FILE, SOURCE, 10)
    files.write(REPORT, "SF:src/main.js\nDA:3,1\nDA:4,0\nend_of_record\n", 20)
    read({ file = FILE, line = 2, last = 5, text = SOURCE, tick = 1 }, function() end)
    local saved = "// note\n" .. SOURCE
    files.write(FILE, saved, 30)

    local result
    read({ file = FILE, line = 3, last = 6, text = saved, tick = 2 }, function(value)
      result = value
    end)

    t.eq({ covered = 1, total = 2 }, result)
  end)

  t.it("keeps coverage from the complete report while a new LCOV record is incomplete", function()
    local read, files, invalidate = make_sut()
    local request = { file = FILE, line = 2, last = 5, text = SOURCE, tick = 1 }
    files.write(FILE, SOURCE, 10)
    files.write(REPORT, "SF:src/main.js\nDA:3,1\nDA:4,0\nend_of_record\n", 20)
    read(request, function() end)
    files.write(REPORT, "SF:src/main.js\nDA:3,1\n", 30)
    invalidate()

    local result
    read(request, function(value)
      result = value
    end)

    t.eq({ covered = 1, total = 2 }, result)
  end)

  t.it("reads a replacement report even when it has an older mtime", function()
    local read, files, invalidate = make_sut()
    local request = { file = FILE, line = 2, last = 5, text = SOURCE, tick = 1 }
    files.write(FILE, SOURCE, 10)
    files.write(REPORT, "SF:src/main.js\nDA:3,1\nDA:4,0\nend_of_record\n", 20)
    read(request, function() end)
    files.write(REPORT, "SF:src/main.js\nDA:3,0\nDA:4,0\nend_of_record\n", 19)
    invalidate()

    local result
    read(request, function(value)
      result = value
    end)

    t.eq({ covered = 0, total = 2 }, result)
  end)

  t.it("attributes a retained zero to the full run even when a smaller run reached the function", function()
    local read, files, invalidate = make_sut()
    local request = { file = FILE, line = 2, last = 5, text = SOURCE, tick = 1 }
    files.write(FILE, SOURCE, 10)
    local full = table.concat({
      "SF:src/main.js\nDA:3,0\nend_of_record",
      "SF:src/other.js\nDA:3,1\nend_of_record",
      "SF:src/third.js\nDA:3,1\nend_of_record",
    }, "\n")
    files.write(REPORT, full, 20)
    read(request, function() end)
    files.write(REPORT, "SF:src/main.js\nDA:3,1\nend_of_record\n", 30)
    invalidate()

    local result
    read(request, function(value)
      result = value
    end)

    t.eq("the last full test run did not reach it", wording.of({ name = "coverage", value = result }))
  end)

  t.it("matches a Go profile at the repository root to the source's inner module", function()
    local profile = "/project/coverage.out"
    local read, files = make_sut(profile, "go")
    local file = "/project/component/pkg/main.go"
    local text = "package pkg\nfunc run() {\n  handle()\n}\n"
    files.write(file, text, 10)
    files.write("/project/component/go.mod", "module example.org/component\n", 1)
    files.write(profile, "mode: set\nexample.org/component/pkg/main.go:2.12,4.2 1 1\n", 20)

    local result
    read({ file = file, line = 2, last = 4, text = text, tick = 1 }, function(value)
      result = value
    end)

    t.eq({ covered = 1, total = 1, unit = "statements" }, result)
  end)

  t.it("counts only Go blocks overlapping the selected function after remapping", function()
    local profile = "/project/cover.out"
    local read, files = make_sut(profile, "go")
    local file = "/project/main.go"
    local text = "package pkg\nfunc before(){ miss() }; func run() {\n  handle()\n}; func after(){ miss() }\n"
    local start = text:match("^[^\n]+\n()")
    local column = text:find("func run()", start, true) - start + 1
    files.write(file, text, 10)
    local report = ([[
mode: set
main.go:2.14,2.24 1 0
main.go:2.%d,4.2 2 1
main.go:4.17,4.26 1 0]]):format(column + 11)
    files.write(profile, report, 20)

    local result
    read({
      file = file,
      line = 3,
      last = 5,
      columns = { start = column, finish = 2 },
      text = "// note\n" .. text,
      tick = 2,
    }, function(value)
      result = value
    end)

    t.eq({ covered = 2, total = 2, unit = "statements" }, result)
  end)

  t.it("reuses an unchanged report when looking up another source file", function()
    local read, files = make_sut()
    local other = "/project/src/other.js"
    files.write(FILE, SOURCE, 10)
    files.write(other, SOURCE, 10)
    files.write(REPORT, "SF:src/main.js\nDA:3,1\nend_of_record\nSF:src/other.js\nDA:3,0\nend_of_record\n", 20)
    read({ file = FILE, line = 2, last = 5, text = SOURCE, tick = 1 }, function() end)

    local result
    read({ file = other, line = 2, last = 5, text = SOURCE, tick = 1 }, function(value)
      result = value
    end)

    t.eq({ covered = 0, total = 1 }, result)
    t.eq(1, files.reads_of(REPORT))
  end)
end)

make_sut = function(path, kind)
  path, kind = path or REPORT, kind or "lcov"
  local files = Files.new()
  local source = require("pantry.sticky-context.read.coverage").new({
    find = function(_, done)
      done({ { path = path, base = "/project", kind = kind, revision = files.revision(path) } })
    end,
    read = files.read,
    lookup = require("pantry.sticky-context.read.coverage_report").new({
      read = files.read,
      normalize = vim.fs.normalize,
      dirname = vim.fs.dirname,
    }),
    buffer = function(request)
      return request.text
    end,
    diff = function(base, current)
      return vim.text.diff(base, current, { result_type = "indices" })
    end,
  })
  return source.read, files, source.invalidate
end
