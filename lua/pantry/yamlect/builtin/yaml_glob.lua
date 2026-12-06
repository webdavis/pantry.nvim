return function(stem)
  return vim.glob.to_lpeg(stem .. ".{yml,yaml}")
end
