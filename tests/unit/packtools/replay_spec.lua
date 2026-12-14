local t = require("test.testutil")

local replay = require("pantry.packtools.adapters.replay")

t.describe("packtools replay", function()
  t.it("runs a group's file autocommands again for an open buffer", function()
    local buffer = vim.api.nvim_create_buf(true, false)
    local seen = {}
    local group = vim.api.nvim_create_augroup("PacktoolsReplay", {})
    t.finally(function()
      vim.api.nvim_del_augroup_by_id(group)
      vim.api.nvim_buf_delete(buffer, { force = true })
    end)
    for _, event in ipairs({ "BufReadPost", "FileType", "BufEnter" }) do
      vim.api.nvim_create_autocmd(event, {
        group = group,
        callback = function(args)
          seen[#seen + 1] = { args.event, args.buf }
        end,
      })
    end

    replay.replay("PacktoolsReplay", buffer)

    t.eq({ { "BufReadPost", buffer }, { "FileType", buffer } }, seen)
    t.eq(true, vim.tbl_contains(replay.groups(), "PacktoolsReplay"))
  end)

  t.it("sources a plugin's ftplugin and indent files for a buffer's file type inside that buffer", function()
    local dir = vim.fn.tempname()
    local marks =
      "vim.g.packtools_settled = vim.list_extend(vim.g.packtools_settled or {}, { '%s', vim.api.nvim_get_current_buf() })"
    for _, path in ipairs({ "ftplugin/packtoolsft.lua", "ftplugin/packtoolsft_extra.lua", "indent/packtoolsft.lua" }) do
      vim.fn.mkdir(vim.fs.dirname(dir .. "/" .. path), "p")
      vim.fn.writefile({ marks:format(path) }, dir .. "/" .. path)
    end
    local buffer = vim.api.nvim_create_buf(true, false)
    vim.bo[buffer].filetype = "packtoolsft"
    t.finally(function()
      vim.api.nvim_buf_delete(buffer, { force = true })
      vim.g.packtools_settled = nil
    end)

    replay.settle({ name = "settler", dir = dir }, buffer)

    t.eq({
      "ftplugin/packtoolsft.lua",
      buffer,
      "ftplugin/packtoolsft_extra.lua",
      buffer,
      "indent/packtoolsft.lua",
      buffer,
    }, vim.g.packtools_settled)
  end)
end)
