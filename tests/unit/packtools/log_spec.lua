local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.adapters.log")
end

t.describe("packtools log", function()
  t.it("reads the lines of the update log", function()
    local log = make_sut()
    local path = vim.fn.tempname()
    vim.fn.writefile({ "# Update 2026-12-14", "oil: aaa -> ccc" }, path)

    t.eq({ "# Update 2026-12-14", "oil: aaa -> ccc" }, log.lines(path))
  end)

  t.it("gives no lines when nothing has been updated yet", function()
    local log = make_sut()

    t.eq({}, log.lines(vim.fn.tempname()))
  end)
end)
