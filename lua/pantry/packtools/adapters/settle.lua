local still_building = require("pantry.packtools.core.still_building")

local now = function()
  return vim.uv.hrtime() / 1e6
end

-- Without a screen a long first build looks like a hang, so the wait names what still builds on stderr.
return function(busy, rows, every)
  local tell = rows and #vim.api.nvim_list_uis() == 0 and still_building(every or 30000, now)
  if tell then
    tell(rows())
  end
  while busy() do
    vim.wait(tell and 1000 or 60000, function()
      return not busy()
    end)
    local line = tell and tell(rows())
    if line then
      io.stderr:write(line, "\n")
    end
  end
end
