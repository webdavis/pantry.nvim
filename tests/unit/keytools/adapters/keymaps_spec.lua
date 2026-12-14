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
    local line = debug.getinfo(1, "l").currentline + 1
    vim.keymap.set("n", "<leader>kq", ":echo 1<CR>", { desc = "Echo one" })

    local records = keymaps.read({ "n" })
    vim.keymap.del("n", "<leader>kq")

    t.eq(
      { mode = "n", keys = { "<Space>", "k", "q" }, desc = "Echo one", id = ":echo 1<CR>", source = here, line = line },
      find(records, "n", "<Space> k q")
    )
  end)

  t.it("names a Lua callback by the file and line that defined it, and keeps that line", function()
    local keymaps = make_sut()
    local line = debug.getinfo(1, "l").currentline + 1
    vim.keymap.set("x", "<C-w>Q", function() end)

    local records = keymaps.read({ "x" })
    vim.keymap.del("x", "<C-w>Q")

    t.eq(
      { mode = "x", keys = { "<C-W>", "Q" }, id = here .. ":" .. line, source = here, line = line },
      find(records, "x", "<C-W> Q")
    )
  end)

  t.it("reads one buffer's file-local mappings with the buffer number", function()
    local keymaps = make_sut()
    local buffer = vim.api.nvim_create_buf(false, true)
    local line = debug.getinfo(1, "l").currentline + 1
    vim.keymap.set("o", "<leader>kw", "iw", { buffer = buffer, desc = "Word" })

    local records = keymaps.read({ "o" }, buffer)
    vim.api.nvim_buf_delete(buffer, { force = true })

    t.eq(
      {
        mode = "o",
        keys = { "<Space>", "k", "w" },
        desc = "Word",
        id = "iw",
        source = here,
        buffer = buffer,
        line = line,
      },
      find(records, "o", "<Space> k w")
    )
  end)

  t.it("names the runtime file of a mapping that Neovim itself set", function()
    local keymaps = make_sut()

    local records = keymaps.read({ "n" })

    t.eq(vim.env.VIMRUNTIME .. "/lua/vim/_core/defaults.lua", find(records, "n", "g x").source)
  end)
end)
