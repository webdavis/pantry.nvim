return function(text, reason, ...)
  if text and text ~= "" then
    return text, ...
  end
  return nil, reason
end
