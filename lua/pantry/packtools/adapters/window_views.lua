local health_view = require("pantry.packtools.core.health_view")
local plugins_view = require("pantry.packtools.core.plugins_view")

return function(actions)
  return {
    {
      name = "plugins",
      show = function()
        local list = actions.list()
        return plugins_view.rows(list), plugins_view.header(list), plugins_view.legend
      end,
    },
    {
      name = "update",
      show = function()
        return { { section = "coming in a later slice", alpha = 0.35 } }, "", { { "]v", "views" }, { "q", "close" } }
      end,
    },
    {
      name = "health",
      show = function()
        local found = actions.health()
        return health_view.rows(found), health_view.header(found), health_view.legend
      end,
    },
  }
end
