local M = {
  run = function(items)
    for _, item in ipairs(items) do
      while item.busy do
        repeat
          if item.ready then
            item:go()
          elseif item.late then
            item:hurry()
          else
            item:wait()
          end
        until item.done
      end
    end
  end,
}

local function helper()
  do
    return 1
  end
end

return M
