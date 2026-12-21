local t = require("test.testutil")

local heavy = function()
  return vim.tbl_filter(function(name)
    return name:find("^pantry%.keytools%.core%.menu") ~= nil
      or name:find("^pantry%.keytools%.core%.popup") ~= nil
      or name:find("^pantry%.keytools%.core%.keys") ~= nil
      or name == "pantry.keytools.adapters.popup"
      or name == "pantry.keytools.adapters.cli"
  end, vim.tbl_keys(package.loaded))
end

t.describe("keytools jar loading", function()
  t.it("loads no menu, popup or check code until a menu or a check is first needed", function()
    local before = {}
    for name, module in pairs(package.loaded) do
      if name:find("^pantry%.keytools") then
        before[name] = module
        package.loaded[name] = nil
      end
    end
    local keytools = require("pantry.keytools")
    t.finally(function()
      keytools.disable()
      for name in pairs(package.loaded) do
        if name:find("^pantry%.keytools") then
          package.loaded[name] = nil
        end
      end
      for name, module in pairs(before) do
        package.loaded[name] = module
      end
    end)

    keytools.setup({ menu = true, hints = true })
    local at_setup = heavy()
    keytools.findings(vim.api.nvim_get_current_buf())

    t.eq({ {}, true }, { at_setup, #heavy() > 0 })
  end)
end)
