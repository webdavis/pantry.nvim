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

  t.it("keeps only the last 200 typed keys", function()
    local typed = make_sut()
    typed.start()

    type_keys("<Esc>" .. ("j"):rep(198) .. "<Esc>ab")
    vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "x", false)

    local list = typed.list()
    t.eq({ 200, "j", "<Esc>", "b" }, { #list, list[1].key, list[198].key, list[200].key })
  end)

  t.it("keeps no key typed after it stops", function()
    local typed = make_sut()
    typed.start()
    type_keys("j")

    typed.stop()
    type_keys("k")

    t.eq({ { key = "j", mode = "n" } }, typed.list())
  end)
end)
