local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.input")
end

t.describe("keytools input adapter", function()
  t.it("reads the next typed key in the written form of the key table", function()
    local input = make_sut()
    vim.api.nvim_feedkeys(vim.keycode("<C-w> "), "n", false)

    local keys = { input.read_key(), input.read_key() }

    t.eq({ "<C-W>", "<Space>" }, keys)
  end)

  t.it("says whether a typed key is waiting, without reading it", function()
    local input = make_sut()
    local before = input.waiting()
    vim.api.nvim_feedkeys("x", "n", false)

    local during = { input.waiting(), input.waiting() }
    local key = input.read_key()

    t.eq({ false, true, true, "x", false }, { before, during[1], during[2], key, input.waiting() })
  end)

  t.it("does the work before waiting for a key, where mappings still apply, and then reads the key", function()
    local input = make_sut()
    local mapped = false
    vim.keymap.set("n", "<Plug>(keytools-probe)", function()
      mapped = true
    end)

    local key = input.read_key_after(5, function()
      vim.cmd("normal " .. vim.keycode("<Plug>(keytools-probe)"))
      vim.api.nvim_feedkeys("x", "n", false)
    end)
    vim.keymap.del("n", "<Plug>(keytools-probe)")

    t.eq({ true, "x" }, { mapped, key })
  end)

  t.it("skips the work when a key comes within the time given", function()
    local input = make_sut()
    local worked = false
    vim.api.nvim_feedkeys("x", "n", false)

    local key = input.read_key_after(50, function()
      worked = true
    end)

    t.eq({ false, "x" }, { worked, key })
  end)
end)
