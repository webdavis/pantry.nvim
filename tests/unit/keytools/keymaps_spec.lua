local t = require("test.testutil")

local here = debug.getinfo(1, "S").source:sub(2)

local make_sut = function()
  return require("pantry.keytools.adapters.keymaps")
end

local find = function(records, mode, keys)
  for _, record in ipairs(records) do
    if record.mode == mode and table.concat(record.keys, " ") == keys then
      return record
    end
  end
end

t.describe("keytools keymaps adapter", function()
  local leader

  t.before_each(function()
    leader = vim.g.mapleader
    vim.g.mapleader = " "
  end)

  t.after_each(function()
    vim.g.mapleader = leader
  end)

  t.it("reads a global mapping with the leader written as the key it is", function()
    local keymaps = make_sut()
    vim.keymap.set("n", "<leader>kq", ":echo 1<CR>", { desc = "Echo one" })

    local records = keymaps.read({ "n" })
    vim.keymap.del("n", "<leader>kq")

    t.eq(
      { mode = "n", keys = { "<Space>", "k", "q" }, desc = "Echo one", id = ":echo 1<CR>", source = here },
      find(records, "n", "<Space> k q")
    )
  end)

  t.it("names a Lua callback by the file and line that defined it", function()
    local keymaps = make_sut()
    local line = debug.getinfo(1, "l").currentline + 1
    vim.keymap.set("x", "<C-w>Q", function() end)

    local records = keymaps.read({ "x" })
    vim.keymap.del("x", "<C-w>Q")

    t.eq(
      { mode = "x", keys = { "<C-W>", "Q" }, id = here .. ":" .. line, source = here },
      find(records, "x", "<C-W> Q")
    )
  end)
end)
