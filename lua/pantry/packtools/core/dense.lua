-- A list written as `cond and entry or nil` leaves holes that end an `ipairs` walk early.
return function(list)
  local dense = {}
  for index = 1, table.maxn(list) do
    dense[#dense + 1] = list[index]
  end
  return dense
end
