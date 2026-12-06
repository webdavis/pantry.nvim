return function(list)
  if getmetatable(list) ~= nil or not vim.islist(list) then
    return nil, "expected a plain list of rules"
  end
  return list
end
