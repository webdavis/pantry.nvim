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
end)
