local t = require("test.testutil")

local here = debug.getinfo(1, "S").source:sub(2)

local make_sut = function()
  return require("pantry.keytools.adapters.recorder")
end

t.describe("keytools recorder", function()
  t.after_each(function()
    make_sut().stop()
    for _, mode in ipairs({ "t", "", "v", "!", "l" }) do
      pcall(vim.api.nvim_del_keymap, mode, "<C-q>r")
    end
  end)

  t.it("records a global mapping set with the file and line that set it", function()
    local recorder = make_sut()
    recorder.start({})

    local line = debug.getinfo(1, "l").currentline + 1
    vim.api.nvim_set_keymap("t", "<C-q>r", "r", {})

    t.eq({ { mode = "t", keys = "<C-Q>r", source = here .. ":" .. line } }, recorder.sets())
  end)

  t.it("names the line that called vim.keymap.set, not Neovim's own file", function()
    local recorder = make_sut()
    recorder.start({})

    local line = debug.getinfo(1, "l").currentline + 1
    vim.keymap.set("t", "<C-q>r", "r")

    t.eq({ { mode = "t", keys = "<C-Q>r", source = here .. ":" .. line } }, recorder.sets())
  end)

  t.it("records a file-local mapping set with its buffer number", function()
    local recorder = make_sut()
    local buffer = vim.api.nvim_create_buf(false, true)
    recorder.start({})

    local line = debug.getinfo(1, "l").currentline + 1
    vim.keymap.set("t", "<C-q>r", "r", { buffer = buffer })
    vim.api.nvim_buf_delete(buffer, { force = true })

    t.eq({ { mode = "t", keys = "<C-Q>r", buffer = buffer, source = here .. ":" .. line } }, recorder.sets())
  end)

  t.it("lists the seed before the sets it records", function()
    local recorder = make_sut()
    local seed = { mode = "n", keys = "gx", source = "/p/a.lua" }
    recorder.start({ seed })

    vim.api.nvim_set_keymap("t", "<C-q>r", "r", {})

    t.eq({ seed, "<C-Q>r" }, { recorder.sets()[1], recorder.sets()[2].keys })
  end)

  t.it("puts the original API functions back when it stops", function()
    local recorder = make_sut()
    local global, buffer = vim.api.nvim_set_keymap, vim.api.nvim_buf_set_keymap
    recorder.start({})

    recorder.stop()

    t.eq({ true, true }, { vim.api.nvim_set_keymap == global, vim.api.nvim_buf_set_keymap == buffer })
  end)

  t.it("records a set for all of normal, visual, select and operator-pending mode once per mode", function()
    local recorder = make_sut()
    recorder.start({})

    vim.api.nvim_set_keymap("", "<C-q>r", "r", {})

    t.eq(
      { "n", "x", "s", "o" },
      vim.tbl_map(function(set)
        return set.mode
      end, recorder.sets())
    )
  end)

  t.it("records a visual, insert-and-command-line or language set once per mode it covers", function()
    local recorder = make_sut()
    recorder.start({})

    vim.api.nvim_set_keymap("v", "<C-q>r", "r", {})
    vim.api.nvim_set_keymap("!", "<C-q>r", "r", {})
    vim.api.nvim_set_keymap("l", "<C-q>r", "r", {})

    t.eq(
      { "x", "s", "i", "c", "i", "c", "l" },
      vim.tbl_map(function(set)
        return set.mode
      end, recorder.sets())
    )
  end)
end)
