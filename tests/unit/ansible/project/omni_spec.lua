local t = require("test.testutil")

t.describe("ansible omnifunc", function()
  t.it("calls a previous omnifunc that is a Lua function and returns its result", function()
    local omni = require("pantry.ansible.project.omni").new()
    local buf = vim.api.nvim_get_current_buf()
    local real_bo = vim.bo
    vim.bo = { [buf] = {
      omnifunc = function(findstart, base)
        return { findstart, base }
      end,
    } }
    local ok, err = pcall(omni.attach, buf)
    vim.bo = real_bo
    assert(ok, err)

    local result = omni.complete(0, "we", function() end)

    t.eq({ 0, "we" }, result)
  end)
end)
