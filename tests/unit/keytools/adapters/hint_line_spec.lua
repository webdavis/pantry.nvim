local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.hint_line")
end

local now = function(run)
  run()
end

local echoed_after = function(typed)
  local real, echoed, asked = vim.api.nvim_echo, {}, {}
  vim.api.nvim_echo = function(...)
    echoed[#echoed + 1] = { ... }
  end
  make_sut().watch(function(command)
    asked[#asked + 1] = command
    return command == "let g:keytools_hint = 1" and { keys = "<C-Q>l" } or nil
  end, now)
  vim.api.nvim_feedkeys(vim.keycode(typed), "xt", false)
  vim.api.nvim_echo = real
  return echoed, asked
end

t.describe("keytools hint line", function()
  t.after_each(function()
    make_sut().stop()
    vim.g.keytools_hint = nil
  end)

  t.it("shows one dim line, kept out of the message history, after a typed command a mapping runs", function()
    local echoed, asked = echoed_after(":let g:keytools_hint = 1<CR>")

    t.eq({ { { { "keytools: <C-Q>l does this", "Comment" } }, false, {} } }, echoed)
    t.eq({ "let g:keytools_hint = 1" }, asked)
  end)

  t.it("asks nothing and shows nothing when the command line was cancelled", function()
    local echoed, asked = echoed_after(":let g:keytools_hint = 1<C-c>")

    t.eq({ {}, {} }, { echoed, asked })
  end)
end)
