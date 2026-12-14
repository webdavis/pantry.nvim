local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.typed")
end

local type_keys = function(keys)
  vim.api.nvim_feedkeys(vim.keycode(keys), "xt", false)
end

t.describe("keytools typed keys", function()
  t.after_each(function()
    make_sut().stop()
  end)

  t.it("keeps each typed key with the mode it was typed in, oldest first", function()
    local typed = make_sut()
    typed.start()

    type_keys("<Esc>jk")
    vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "x", false)

    t.eq({
      { key = "<Esc>", mode = "n" },
      { key = "j", mode = "n" },
      { key = "k", mode = "n" },
    }, typed.list())
  end)
end)
