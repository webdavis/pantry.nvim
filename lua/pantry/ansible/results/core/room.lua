return function(width, used, wrap)
  if wrap and used > width then
    used = (used - 1) % width + 1
  end
  return width - used - 1
end
