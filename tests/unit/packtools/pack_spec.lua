local t = require("test.testutil")

local make_sut = function(failure)
  local seen = { problems = {} }
  local pack = {
    add = function(specs, opts)
      seen.specs, seen.opts = specs, opts
      if failure then
        error(failure, 0)
      end
    end,
  }
  local notice = function(problem)
    seen.problems[#seen.problems + 1] = problem
  end
  return require("pantry.packtools.adapters.pack").new(pack, notice), seen
end

t.describe("packtools pack", function()
  t.it("adds the plugins with an address to vim.pack without loading them", function()
    local pack, seen = make_sut()

    pack.add({
      { name = "oil", src = "https://github.com/stevearc/oil.nvim", version = "v2" },
      { name = "mine", dir = "/code/mine" },
    })

    t.eq({ { name = "oil", src = "https://github.com/stevearc/oil.nvim", version = "v2" } }, seen.specs)
    t.eq({ load = false, confirm = false }, seen.opts)
  end)
end)
