return function(width, used, wrap)
  if wrap and used > width then
    used = used % width
  end
  return width - used - 1
end
