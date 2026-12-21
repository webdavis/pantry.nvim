local update_view = require("pantry.packtools.core.update_view")

local updated = function(state, actions, names, keys)
  local rows = actions.update(names)
  keys.said(rows, "updated")
  local done = {}
  for _, row in ipairs(rows) do
    done[row.plugin] = done[row.plugin] or row.to ~= nil
  end
  state.pending = vim.tbl_filter(function(row)
    return not done[row.plugin]
  end, state.pending)
  state.render()
end

return function(state, buf, actions, keys)
  local map = keys.row_map(state, buf)
  map("u", function(name, row)
    if not row.updatable then
      vim.notify("packtools: " .. name .. " has nothing new to update")
    elseif row.held then
      vim.notify("packtools: " .. name .. " is held " .. row.held)
    elseif keys.confirmed("Update " .. name .. "?") then
      updated(state, actions, { name }, keys)
    end
  end)
  map("s", function(name)
    state.skipped[name] = not state.skipped[name] or nil
    state.render()
  end)
  vim.keymap.set("n", "U", function()
    local names = update_view.apply_all(state.pending, actions.list(), state.skipped)
    if #names == 0 then
      vim.notify("packtools: nothing to update")
    elseif keys.confirmed(("Update %s?"):format(table.concat(names, ", "))) then
      updated(state, actions, names, keys)
    end
  end, { buffer = buf, nowait = true })
end
