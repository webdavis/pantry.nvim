local health_view = require("pantry.packtools.core.health_view")
local plugins_view = require("pantry.packtools.core.plugins_view")
local update_view = require("pantry.packtools.core.update_view")

-- Fetches in a coroutine so the window stays usable; the view redraws when the fetch ends.
local fetch = function(state, actions)
  if state.fetching then
    return
  end
  state.fetching = true
  coroutine.wrap(function()
    local ok, rows = pcall(actions.pending, nil, function(done, total)
      state.progress = { done = done, total = total }
      if state.name() == "update" and not state.pending then
        state.render()
      end
    end)
    if not ok then
      vim.notify("packtools: could not fetch the new commits: " .. tostring(rows), vim.log.levels.ERROR)
    end
    state.pending = ok and rows or {}
    if state.name() == "update" then
      state.render()
    end
  end)()
end

return function(actions)
  return {
    {
      name = "plugins",
      show = function(state)
        -- Walking every plugin folder takes a moment, so sizes come after the window first shows.
        if not state.sizes then
          state.sizes = {}
          vim.schedule(function()
            state.sizes = actions.size()
            if state.name() == "plugins" then
              state.render()
            end
          end)
        end
        local list, measures = actions.list(), plugins_view.measures(actions.times(), state.sizes)
        return plugins_view.rows(list, measures, state.width), plugins_view.header(list, measures), plugins_view.legend
      end,
    },
    {
      name = "update",
      enter = function(state)
        fetch(state, actions)
      end,
      show = function(state)
        local list = actions.list()
        local args = { state.pending, list, state.skipped, state.progress }
        return update_view.rows(unpack(args)), update_view.header(unpack(args)), update_view.legend
      end,
    },
    {
      name = "health",
      show = function()
        local found = actions.health()
        return health_view.rows(found), health_view.header(found, tostring(vim.version())), health_view.legend
      end,
    },
  }
end
