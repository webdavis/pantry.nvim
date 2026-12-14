local t = require("test.testutil")

local searcher = require("pantry.packtools.adapters.searcher")

t.describe("packtools searcher", function()
  t.after_each(function()
    searcher.remove()
  end)

  t.it("keeps one wake-up step when it is added twice", function()
    local before = #package.loaders

    searcher.add(function() end)
    searcher.add(function() end)

    t.eq(before + 1, #package.loaders)
  end)

  t.it("finds a module once the wake-up step has put its plugin on the path", function()
    local plugin = vim.fn.tempname()
    vim.fn.mkdir(plugin .. "/lua", "p")
    vim.fn.writefile({ "return 'awake'" }, plugin .. "/lua/sleeper_mod.lua")

    searcher.add(function(name)
      if name ~= "sleeper_mod" then
        return false
      end
      vim.opt.runtimepath:append(plugin)
      return true
    end)

    t.eq("awake", require("sleeper_mod"))
  end)
end)
