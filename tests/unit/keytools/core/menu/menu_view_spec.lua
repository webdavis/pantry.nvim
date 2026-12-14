local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.core.menu.menu_view").new()
end

t.describe("keytools menu view", function()
  t.it("moves the selection down with ctrl-n and up with ctrl-p, even while filtering", function()
    local view = make_sut()

    local moved = {}
    for _, key in ipairs({ "<C-N>", "<C-N>", "/", "<C-P>" }) do
      view.press(key)
      moved[#moved + 1] = view.selected
    end

    t.eq({ 1, 2, 2, 1 }, moved)
  end)

  t.it("leaves ctrl-n to a key of the menu that it names", function()
    local view = make_sut()

    t.eq({ false, nil }, { view.press("<C-N>", { key = "<C-N>" }), view.selected })
  end)
end)
