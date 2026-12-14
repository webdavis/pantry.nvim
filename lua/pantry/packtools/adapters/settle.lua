return function(busy)
  while busy() do
    vim.wait(60000, function()
      return not busy()
    end)
  end
end
