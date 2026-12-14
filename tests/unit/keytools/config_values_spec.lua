local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.config")
end

t.describe("keytools config of live values", function()
  t.it("marks no key as a toggle by default, and rejects toggles that are not keys to functions", function()
    local config = make_sut()

    local problem = function(toggles)
      return select(2, pcall(config.resolve, { toggles = toggles }))
    end

    t.eq({}, config.resolve({}).toggles)
    t.eq(true, problem("wrap"):find("pantry.keytools.toggles: expected table", 1, true) ~= nil)
    t.eq(true, problem({ ["<leader>uw"] = true }):find("pantry.keytools.toggles.<leader>uw", 1, true) ~= nil)
    t.eq(true, (pcall(config.resolve, { toggles = { ["<leader>uw"] = function() end } })))
  end)

  t.it("marks no prefix as sticky by default, and rejects a sticky option that is not a list of keys", function()
    local config = make_sut()

    local problem = function(sticky)
      return select(2, pcall(config.resolve, { sticky = sticky }))
    end

    t.eq({}, config.resolve({}).sticky)
    t.eq(true, problem("<c-w>"):find("pantry.keytools.sticky: expected a list of keys", 1, true) ~= nil)
    t.eq(true, problem({ "<c-w>", 1 }):find("pantry.keytools.sticky[2]", 1, true) ~= nil)
    t.eq(true, (pcall(config.resolve, { sticky = { "<c-w>" } })))
  end)

  t.it("turns no prefix into a list by default, and takes only buffers or windows as a list", function()
    local config = make_sut()

    local problem = select(2, pcall(config.resolve, { lists = { ["<leader>b"] = "files" } }))

    t.eq({}, config.resolve({}).lists)
    t.eq(true, problem:find('pantry.keytools.lists.<leader>b: expected "buffers" or "windows"', 1, true) ~= nil)
    t.eq(true, (pcall(config.resolve, { lists = { ["<leader>b"] = "buffers", ["<c-w>l"] = "windows" } })))
  end)
end)
