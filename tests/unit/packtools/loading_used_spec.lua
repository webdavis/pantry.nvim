local t = require("test.testutil")

local make_sut = require("tests.helpers.packtools_loading")

t.describe("packtools loading a plugin only when used", function()
  t.it("leaves a used plugin out of the late batch and reports no problem", function()
    local loading, seen = make_sut()
    loading.start({ { src = "tpope/vim-fugitive", when = "used" } })

    seen.moment()

    t.eq({ {}, {} }, {
      vim.tbl_filter(function(step)
        return step[1] == "packadd" or step[1] == "problem"
      end, seen.steps),
      loading.problems(),
    })
  end)
end)
