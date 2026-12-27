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
end)
