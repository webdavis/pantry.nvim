local t = require("test.testutil")

local REPORT = [[
{
  "reportFormat": "CTRF",
  "results": {
    "summary": { "stop": 1796277801958 },
    "tests": [{
      "filePath": "test_path.py",
      "name": "test_path.py::test_keeps_entries[/bin]",
      "line": 6,
      "status": "failed",
      "message": "expected an empty entry",
      "stop": 1796277801952,
      "parameters": { "path": "/bin" }
    }, {
      "filePath": "test_path.py",
      "name": "test_puts_mason_first",
      "status": "passed"
    }]
  }
}
]]

local make_sut

t.describe("sticky-context CTRF reports", function()
  t.it("keeps the result and time of each test, including parameter cases", function()
    local read = make_sut()

    local records = read(REPORT, 1796277900000)

    t.eq({
      {
        file = "test_path.py",
        name = "test_path.py::test_keeps_entries[/bin]",
        line = 6,
        status = "failed",
        message = "expected an empty entry",
        time = 1796277801952,
        parameters = { path = "/bin" },
      },
      { file = "test_path.py", name = "test_puts_mason_first", status = "passed", time = 1796277801958 },
    }, records)
  end)
end)

make_sut = function()
  return require("pantry.sticky-context.read.ctrf").new({ decode = vim.json.decode })
end
