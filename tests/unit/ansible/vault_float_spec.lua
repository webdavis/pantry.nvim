local t = require("test.testutil")

t.describe("ansible vault float", function()
  t.it("shows a value in a float as tall as its lines", function()
    local float = require("pantry.ansible.vault.float").new({ notify = function() end })

    float.show({ "one", "two", "three" }, vim.api.nvim_create_augroup("vault_float_spec", {}))

    local heights = {}
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_get_config(win).relative ~= "" then
        table.insert(heights, vim.api.nvim_win_get_height(win))
      end
    end
    float.close_all()
    vim.api.nvim_del_augroup_by_name("vault_float_spec")
    -- Neovim never reaches SafeState in this runner, so matchparen's one-shot autocmds would stay waiting.
    vim.api.nvim_exec_autocmds("SafeState", {})
    t.eq({ 3 }, heights)
  end)

  t.it("a value's float closes when the editor changes size, as its width no longer fits", function()
    local float = require("pantry.ansible.vault.float").new({ notify = function() end })
    float.show({ ("x"):rep(70) }, vim.api.nvim_create_augroup("vault_float_spec", {}))
    t.finally(function()
      float.close_all()
      vim.api.nvim_del_augroup_by_name("vault_float_spec")
      vim.api.nvim_exec_autocmds("SafeState", {})
    end)

    vim.api.nvim_exec_autocmds("VimResized", {})

    t.eq(
      true,
      vim.wait(200, function()
        return #vim.api.nvim_list_wins() == 1
      end)
    )
  end)
end)
