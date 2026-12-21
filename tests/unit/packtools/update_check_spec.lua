local t = require("test.testutil")

t.describe("packtools update check state", function()
  t.it("reads the state file once and keeps it in memory", function()
    local file = vim.fn.stdpath("state") .. "/packtools/update_check.json"
    vim.fn.mkdir(vim.fs.dirname(file), "p")
    vim.fn.writefile({ '{"checked":1,"count":2}' }, file)
    package.loaded["pantry.packtools.adapters.update_check"] = nil
    local update_check = require("pantry.packtools.adapters.update_check")

    local first = update_check.read().count
    vim.fn.writefile({ '{"checked":1,"count":5}' }, file)

    t.eq({ 2, 2 }, { first, update_check.read().count })
    vim.fn.delete(file)
  end)
end)
