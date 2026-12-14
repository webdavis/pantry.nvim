local seed = tonumber(table.remove(_G.arg, 1))
local runner = table.remove(_G.arg, 1)

-- The harness sorts the test files by name before it runs them. This shuffles them after the sort.
local sort = table.sort
table.sort = function(list, less)
  sort(list, less)
  if list[1] and list[1].display_name then
    table.sort = sort
    math.randomseed(seed)
    for last = #list, 2, -1 do
      local other = math.random(last)
      list[last], list[other] = list[other], list[last]
    end
  end
end

dofile(runner)
