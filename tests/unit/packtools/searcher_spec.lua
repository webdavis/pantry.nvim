local t = require("test.testutil")

local make_sut = function()
  local searcher = require("pantry.packtools.adapters.searcher").new()
  local runtimepath = vim.o.runtimepath
  t.finally(function()
    searcher.remove()
    vim.o.runtimepath = runtimepath
    package.loaded.sleeper_mod, package.loaded.broken_mod = nil, nil
  end)
  return searcher
end

t.describe("packtools searcher", function()
  t.it("keeps one wake-up step when it is added twice", function()
    local searcher = make_sut()
    local before = #package.loaders

    searcher.add(function() end)
    searcher.add(function() end)

    t.eq(before + 1, #package.loaders)
  end)

  t.it("finds a module once the wake-up step has put its plugin on the path", function()
    local searcher = make_sut()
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

  t.it("gives a module's own error when the plugin's setup failed to require it while it woke", function()
    local searcher = make_sut()
    local plugin = vim.fn.tempname()
    vim.fn.mkdir(plugin .. "/lua", "p")
    vim.fn.writefile({ "error('broken inside')" }, plugin .. "/lua/broken_mod.lua")
    searcher.add(function(name)
      if name ~= "broken_mod" then
        return false
      end
      vim.opt.runtimepath:append(plugin)
      pcall(require, "broken_mod")
      return true
    end)

    local ok, wrong = pcall(require, "broken_mod")

    t.eq({ false, true }, { ok, tostring(wrong):find("broken inside", 1, true) ~= nil })
  end)
end)
