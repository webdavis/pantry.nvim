local t = require("test.testutil")

local helptools = require("pantry.helptools")

t.describe("helptools sidebar setup", function()
  t.after_each(function()
    pcall(vim.api.nvim_del_user_command, "HelptoolsSidebar")
    pcall(vim.keymap.del, "n", "<F7>")
  end)

  t.it("adds neither a command nor a key unless asked", function()
    helptools.setup()

    t.eq({ false, "" }, { vim.fn.exists(":HelptoolsSidebar") == 2, vim.fn.maparg("<F7>", "n") })
  end)

  t.it("adds the :HelptoolsSidebar command and the key it is given", function()
    helptools.setup({ sidebar = { command = true, key = "<F7>" } })

    t.eq({ true, "Open the helptools sidebar" }, {
      vim.fn.exists(":HelptoolsSidebar") == 2,
      vim.fn.maparg("<F7>", "n", false, true).desc,
    })
  end)

  t.it("leaves a key the owner already mapped alone", function()
    vim.keymap.set("n", "<F7>", "<Nop>", { desc = "mine" })
    helptools.setup({ sidebar = { key = "<F7>" } })

    t.eq("mine", vim.fn.maparg("<F7>", "n", false, true).desc)
  end)

  t.it("opens no sidebar outside a help page", function()
    vim.cmd("enew")
    local wins = #vim.api.nvim_tabpage_list_wins(0)

    t.eq({ nil, wins }, { helptools.sidebar(), #vim.api.nvim_tabpage_list_wins(0) })
  end)
end)
