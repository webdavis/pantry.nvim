local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.store")
end

local folder

t.describe("keytools store", function()
  t.before_each(function()
    folder = vim.fn.tempname()
  end)

  t.after_each(function()
    vim.fn.delete(folder, "rf")
  end)

  t.it("reads a missing file as no counts", function()
    local store = make_sut()

    local counts = store.read(folder .. "/usage.json")

    t.eq({}, counts)
  end)
end)
