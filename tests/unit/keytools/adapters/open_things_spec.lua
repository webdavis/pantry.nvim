local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.open_things")
end

t.describe("keytools open buffers and windows adapter", function()
  t.it("lists each listed buffer with its number, file name and whether it changed", function()
    local things = make_sut()
    local buffer = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_buf_set_name(buffer, vim.fn.tempname() .. "/alpha.txt")
    vim.api.nvim_buf_set_lines(buffer, 0, -1, false, { "changed" })

    local found = vim.tbl_filter(function(thing)
      return thing.number == buffer
    end, things.buffers())
    vim.api.nvim_buf_delete(buffer, { force = true })

    t.eq({ { number = buffer, name = "alpha.txt", modified = true } }, found)
  end)

  t.it("lists the windows of the tab by number with the file each shows", function()
    local things = make_sut()
    local buffer = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_buf_set_name(buffer, vim.fn.tempname() .. "/beta.txt")
    local window = vim.api.nvim_open_win(buffer, false, { split = "below", noautocmd = true })

    local found = things.windows()
    vim.api.nvim_win_close(window, true)
    vim.api.nvim_buf_delete(buffer, { force = true })

    t.eq({ number = 2, name = "beta.txt" }, found[2])
  end)
end)
