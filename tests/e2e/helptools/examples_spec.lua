local t = require("test.testutil")

local helptools = require("pantry.helptools")

t.describe("helptools examples", function()
  require("tests.helpers.helptools_data")()

  t.it("gives the settings each options example of a built page changes", function()
    local dir = vim.fs.joinpath(vim.fn.tempname(), "sampled")
    vim.fn.mkdir(dir .. "/plugin", "p")
    vim.fn.writefile({
      "# sampled",
      "",
      "A plugin.",
      "",
      "```lua",
      'require("sampled").setup({ size = 3 })',
      "```",
      "",
      "```lua",
      "{ size = 3 }",
      "```",
    }, dir .. "/README.md")
    helptools.build("sampled", dir)

    local found = helptools.examples("sampled")

    vim.fn.delete(vim.fs.dirname(dir), "rf")
    t.eq({ false, true, { { path = "size", example = 3 } } }, { found[1].runnable, found[2].runnable, found[2].rows })
  end)
end)
