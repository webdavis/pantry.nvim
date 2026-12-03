local t = require("test.testutil")
local Files = require("tests.helpers.coverage_files")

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
end)

make_sut = function()
  local files = Files.new()
  local source = require("pantry.sticky-context.read.coverage").new({
    find = function(_, done)
      done({ { path = REPORT, base = "/project", kind = "lcov" } })
    end,
    read = files.read,
    buffer = function(request)
      return request.text
    end,
    diff = function(base, current)
      return vim.text.diff(base, current, { result_type = "indices" })
    end,
    normalize = vim.fs.normalize,
  })
  return source.read, files, source.invalidate
end
