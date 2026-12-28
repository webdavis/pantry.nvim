return function(line_width, text_width, wrap, leftcol)
  local used = wrap and (line_width - 1) % text_width + 1 or math.max(line_width - leftcol, 0)
  return text_width - (line_width == 0 and 0 or used) - 1
end
