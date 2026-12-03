local t = require("test.testutil")
local cache = require("pantry.search.cache")
local eq = t.eq

t.describe("search cache", function()
  local make_sut = function()
    local registry = cache.new()
    registry.attach()
    t.finally(function()
      vim.api.nvim_del_augroup_by_name("pantry.search.cache")
    end)
    return registry
  end

  t.it("what is kept for a window goes when the window closes", function()
    local kept = make_sut().win()
    local win = vim.api.nvim_open_win(0, false, { split = "below", win = 0 })
    t.finally(function()
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_close(win, true)
      end
    end)
    kept[win] = "seen"

    vim.api.nvim_win_close(win, true)

    eq(nil, kept[win])
  end)

  t.it("what is kept for a buffer goes when the buffer is wiped", function()
    local kept = make_sut().buf()
    local buf = vim.api.nvim_create_buf(false, true)
    kept[buf] = "scanned"

    vim.api.nvim_buf_delete(buf, { force = true })

    eq(nil, kept[buf])
  end)

  t.it("clear() drops everything that is kept and says what it dropped", function()
    local cache = cache.new()
    local dropped = {}
    local wins = cache.win(function(entry)
      table.insert(dropped, entry)
    end)
    local bufs = cache.buf()
    wins[vim.api.nvim_get_current_win()] = "seen"
    bufs[vim.api.nvim_get_current_buf()] = "scanned"

    cache.clear()

    eq({ {}, {}, { "seen" } }, { wins, bufs, dropped })
  end)
end)
