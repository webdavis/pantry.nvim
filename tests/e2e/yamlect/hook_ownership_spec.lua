local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect pattern ownership", function()
  Helpers.new_child()

  t.it("does not overwrite a user replacement when it is disabled", function()
    local filetype = n.exec_lua(function()
      local yamlect = require("pantry.yamlect")
      yamlect.setup()
      vim.filetype.add({ pattern = { [".*%.[y]a?ml"] = "example.after" } })

      yamlect.disable()

      return (vim.filetype.match({ filename = "file.yml" }))
    end)

    t.eq("example.after", filetype)
  end)
end)
