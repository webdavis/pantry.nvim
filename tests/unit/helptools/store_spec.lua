local t = require("test.testutil")

local new_store = require("pantry.helptools.core.store")

local memory = function()
  local saved
  return {
    read = function()
      return saved and vim.deepcopy(saved)
    end,
    write = function(state)
      saved = vim.deepcopy(state)
    end,
  }
end

t.describe("helptools store", function()
  t.it("lists pins in the order they were added", function()
    local store = new_store(memory())

    store.pin("oil.nvim-options")
    store.pin("gitsigns.nvim-settings")

    t.eq({ "oil.nvim-options", "gitsigns.nvim-settings" }, store.pins())
  end)
end)
