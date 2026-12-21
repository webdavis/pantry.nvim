local M = {}

local SCOPED = { "u", "K", "r", "x", "gx", "gf" }

local said = function(rows, done)
  local text = vim.tbl_map(function(row)
    return row.plugin .. " " .. (row.message or done)
  end, rows or {})
  vim.notify("packtools: " .. (#text > 0 and table.concat(text, "\n") or "nothing changed"))
end

local confirmed = function(question)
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

local plugin_maps = function(state, buf, actions, source_of)
  local map = M.row_map(state, buf)
  map("u", function(name)
    said(actions.update({ name }), "updated")
    state.render()
  end)
  map("r", function(name)
    if confirmed("Restore " .. name .. " to its version before the last update?") then
      said(actions.undo(name), "restored")
      state.render()
    end
  end)
  map("x", function(name)
    if confirmed("Delete the plugin " .. name .. " from disk?") then
      said(actions.clean(name), "deleted")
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

local VIEW_MAPS = { plugins = plugin_maps, health = health_maps }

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
