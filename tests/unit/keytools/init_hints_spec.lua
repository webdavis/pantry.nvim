local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools")
end

local hint_watchers = function()
  local ok, found = pcall(vim.api.nvim_get_autocmds, { group = "pantry.keytools.hints", event = "CmdlineLeave" })
  return ok and #found or 0
end

t.describe("keytools jar hints", function()
  t.after_each(function()
    make_sut().disable()
  end)

  t.it("names the mapping that runs a command, preferring one in the current file", function()
    local keytools = make_sut()
    vim.keymap.set("n", "<C-q>e", "<Cmd>echo 'hint'<CR>", { desc = "Echo" })
    vim.keymap.set("n", "<C-q>f", "<Cmd>echo 'hint'<CR>", { buffer = 0 })
    keytools.setup({})

    local hint = keytools.hint("echo 'hint'")
    vim.keymap.del("n", "<C-q>e")
    vim.keymap.del("n", "<C-q>f", { buffer = 0 })

    t.eq({ mode = "n", keys = "<C-Q>f" }, hint)
  end)

  t.it("watches the typed commands for a hint when hints are on", function()
    local keytools = make_sut()

    keytools.setup({})

    t.eq(1, hint_watchers())
  end)

  t.it("watches no typed command when hints are off", function()
    local keytools = make_sut()

    keytools.setup({ hints = false })

    t.eq(0, hint_watchers())
  end)
end)
