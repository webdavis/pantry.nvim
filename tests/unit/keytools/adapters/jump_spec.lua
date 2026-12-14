local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.jump")
end

local LINES = { "local x = 1", 'vim.keymap.set("n", "<leader>w", "<Cmd>write<CR>")', "local y = 2", "", "" }

local opened = function(jump, record, sets)
  local file = vim.fn.tempname() .. ".txt"
  vim.fn.writefile(LINES, file)
  local before, ignored = vim.api.nvim_get_current_buf(), vim.o.eventignore
  local start = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(start, 0, -1, true, { "not empty, so :edit opens a buffer of its own" })
  if type(sets) == "function" then
    sets = sets(file)
  end
  vim.o.eventignore = "all"
  vim.api.nvim_set_current_buf(start)
  jump.to(vim.tbl_extend("force", { mode = "n", keys = { "<Space>", "w" }, source = file }, record), sets, "<Space>")
  local at = { vim.api.nvim_buf_get_name(0) == vim.fn.resolve(file) or vim.api.nvim_buf_get_name(0) == file }
  at[2] = vim.api.nvim_win_get_cursor(0)[1]
  local buffer = vim.api.nvim_get_current_buf()
  vim.api.nvim_set_current_buf(before)
  vim.api.nvim_buf_delete(buffer, { force = true })
  vim.api.nvim_buf_delete(start, { force = true })
  vim.o.eventignore = ignored
  vim.fn.delete(file)
  return at
end

t.describe("keytools jump adapter", function()
  t.it("opens the file that set a mapping at the line that set it", function()
    t.eq({ true, 3 }, opened(make_sut(), { line = 3 }))
  end)

  t.it("takes the line from the recorded sets when Neovim reports none", function()
    local sets = function(file)
      return { { mode = "n", keys = "<Space>w", source = file .. ":4" } }
    end

    t.eq({ true, 4 }, opened(make_sut(), {}, sets))
  end)

  t.it("finds the line that writes the key, the leader as <leader>, when nothing else knows it", function()
    t.eq({ true, 2 }, opened(make_sut(), {}, {}))
  end)

  t.it("opens the help topic of one of Neovim's own keys", function()
    local asked
    rawset(vim.cmd, "help", function(topic)
      asked = topic
    end)

    make_sut().to({ mode = "n", keys = { "g", "?" }, tag = "g?" }, {}, "<Space>")
    rawset(vim.cmd, "help", nil)

    t.eq("g?", asked)
  end)
end)
