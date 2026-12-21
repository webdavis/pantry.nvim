local t = require("test.testutil")

local helptools = require("pantry.helptools")

t.describe("helptools plugin keys", function()
  t.it("gives the mappings that a set-up keytools says the plugin owns", function()
    local dir = vim.fs.joinpath(vim.fn.tempname(), "keyed")
    vim.fn.mkdir(dir .. "/plugin", "p")
    vim.opt.rtp:append(dir)
    local saved = package.loaded["pantry.keytools"]
    local mine = { mode = "n", lhs = "-", owner = "keyed" }
    package.loaded["pantry.keytools"] = {
      is_enabled = function()
        return true
      end,
      keys = function()
        return { mine, { mode = "n", lhs = "s", owner = "other" } }
      end,
    }

    local keys = helptools.plugin("keyed").keys

    package.loaded["pantry.keytools"] = saved
    vim.opt.rtp:remove(dir)
    vim.fn.delete(vim.fs.dirname(dir), "rf")
    t.eq({ mine }, keys)
  end)
end)
