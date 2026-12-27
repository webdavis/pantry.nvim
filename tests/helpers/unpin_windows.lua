return function()
  if vim.fn.exists("+winpinned") == 1 then
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      vim.wo[win].winpinned = false
    end
  end
end
