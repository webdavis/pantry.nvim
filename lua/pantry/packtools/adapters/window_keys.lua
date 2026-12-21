local M = {}

local SCOPED = { "u", "K", "r", "x", "gx", "gf", "s", "U" }

M.said = function(rows, done)
  local text = vim.tbl_map(function(row)
    return row.plugin .. " " .. (row.message or done)
  end, rows or {})
  vim.notify("packtools: " .. (#text > 0 and table.concat(text, "\n") or "nothing changed"))
end

M.confirmed = function(question)
  return vim.fn.confirm(question, "&Yes\n&No", 2) == 1
end

M.row_map = function(state, buf)
  return function(lhs, run)
    vim.keymap.set("n", lhs, function()
      local row = state.plugin()
      if row and row.name then
        run(row.name, row)
      end
    end, { buffer = buf, nowait = #lhs == 1 })
  end
end

local go_to = function(state)
  return function(name)
    local found = vim.fn.systemlist({ "rg", "-l", "-F", name, vim.fn.stdpath("config") })
    if vim.v.shell_error == 0 and found[1] then
      state.close()
      vim.cmd.edit(vim.fn.fnameescape(found[1]))
    else
      vim.notify("packtools: no setup file names " .. name)
    end
  end
end

-- Git must not work on a plugin the update check is fetching, and a change makes that check stale.
local change_map = function(state, buf)
  local map = M.row_map(state, buf)
  return function(lhs, run)
    map(lhs, function(name, row)
      if state.fetching and not state.pending then
        return vim.notify("packtools: wait until the update check has fetched")
      end
      run(name, row)
      state.pending, state.fetching = nil, nil
    end)
  end
end

local plugin_maps = function(state, buf, actions, source_of)
  local map, change = M.row_map(state, buf), change_map(state, buf)
  change("u", function(name, row)
    if row.held then
      vim.notify("packtools: " .. name .. " is held " .. row.held)
    elseif M.confirmed("Update " .. name .. "?") then
      M.said(actions.update({ name }), "updated")
      state.render()
    end
  end)
  change("r", function(name)
    if M.confirmed("Restore " .. name .. " to its version before the last update?") then
      M.said(actions.undo(name), "restored")
      state.render()
    end
  end)
  change("x", function(name)
    if M.confirmed("Delete the plugin " .. name .. " from disk?") then
      M.said(actions.clean(name), "deleted")
      state.render()
    end
  end)
  map("K", function(name)
    local hits = vim.tbl_filter(function(line)
      return line:find(name, 1, true) ~= nil
    end, actions.log())
    vim.notify(#hits > 0 and table.concat(hits, "\n") or ("packtools: no log for " .. name))
  end)
  map("gx", function(name)
    local source = source_of(name)
    if source and source:match("^https?://") then
      vim.ui.open(source)
    else
      vim.notify("packtools: " .. name .. " has no web page")
    end
  end)
  map("gf", go_to(state))
end

local health_maps = function(state, buf)
  M.row_map(state, buf)("gf", go_to(state))
  vim.keymap.set("n", "r", state.render, { buffer = buf, nowait = true })
end

local update_maps = function(state, buf, actions)
  require("pantry.packtools.adapters.window_update_keys")(state, buf, actions, M)
end

local VIEW_MAPS = { plugins = plugin_maps, update = update_maps, health = health_maps }

M.new = function(actions, source_of)
  return function(state, buf)
    local map = function(lhs, run)
      vim.keymap.set("n", lhs, run, { buffer = buf, nowait = #lhs == 1 })
    end
    local scoped = function()
      for _, lhs in ipairs(SCOPED) do
        pcall(vim.keymap.del, "n", lhs, { buffer = buf })
      end
      if VIEW_MAPS[state.name()] then
        VIEW_MAPS[state.name()](state, buf, actions, source_of)
      end
    end
    local switch = function(by)
      return function()
        state.cycle(by)
        scoped()
      end
    end
    map("q", state.close)
    map("]v", switch(1))
    map("[v", switch(-1))
    scoped()
  end
end

return M
