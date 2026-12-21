local t = require("test.testutil")

local plugin_keys = require("pantry.helptools.core.plugin_keys")

local keytools = function(enabled, mappings)
  return {
    is_enabled = function()
      return enabled
    end,
    keys = function()
      return mappings
    end,
  }
end

t.describe("helptools plugin keys", function()
  t.it("gives the mappings keytools names the plugin as owner of", function()
    local open = { mode = "n", lhs = "-", owner = "oil.nvim" }
    local other = { mode = "n", lhs = "s", owner = "flash.nvim" }

    t.eq({ open }, plugin_keys(keytools(true, { open, other }), "oil.nvim"))
  end)

  t.it("gives no keys when keytools is missing or not set up", function()
    t.eq({}, { plugin_keys(nil, "oil.nvim"), plugin_keys(keytools(false, {}), "oil.nvim") })
  end)
end)
