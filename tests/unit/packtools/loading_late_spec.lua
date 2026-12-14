local t = require("test.testutil")

local make_sut = require("tests.helpers.packtools_loading")

local packadds = function(seen)
  return vim.tbl_map(
    function(step)
      return step[2]
    end,
    vim.tbl_filter(function(step)
      return step[1] == "packadd"
    end, seen.steps)
  )
end

t.describe("packtools loading late plugins", function()
  t.it("stops loading the late plugins of a list that a new setup has replaced", function()
    local loading, seen = make_sut()
    loading.start({ { src = "stevearc/oil.nvim" }, { src = "folke/flash.nvim" } })
    local turn
    seen.late(function(next)
      turn = next
    end)

    loading.start({})
    turn()

    t.eq({ "oil.nvim" }, packadds(seen))
  end)
end)
