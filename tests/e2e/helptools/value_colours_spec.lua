local t = require("test.testutil")

local helptools = require("pantry.helptools")

t.describe("helptools value colours", function()
  require("tests.helpers.helptools_data")()

  t.it("colours the setting values of a built page by their type when it opens", function()
    helptools.setup()
    require("pantry.helptools.adapters.help_folder").write("tinted", {
      "*tinted.txt*",
      "Settings                                                     *tinted-settings*",
      '  float.border  = "rounded"',
      "  float.padding = 2",
    }, "tinted-reference")
    vim.cmd("help tinted-settings")

    local marks = vim.api.nvim_buf_get_extmarks(0, -1, 0, -1, { details = true })
    vim.cmd("helpclose")
    t.eq(
      { { 2, 18, "String" }, { 3, 18, "Number" } },
      vim.tbl_map(function(mark)
        return { mark[2], mark[3], mark[4].hl_group }
      end, marks)
    )
  end)
end)
