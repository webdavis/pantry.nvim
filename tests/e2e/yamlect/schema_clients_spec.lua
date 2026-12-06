local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect schemas for multiple clients", function()
  Helpers.new_child([[vim.cmd.filetype("on"); require("pantry.yamlect").setup()]])

  t.it("does not replace another client's map when the first client detaches", function()
    local first, second, first_binding, second_binding = unpack(n.exec_lua(function()
      local fake = require("tests.e2e.yamlect.schema_server")
      local open = fake.workspace()
      local left = open("left.yaml", { "# yamlect: kubernetes" })
      local right = open("right.yaml", { "# yamlect: kubernetes" })
      local first = fake.new("yamlls")
      local second = fake.new("yamlls")
      local first_client = first.attach(left)
      second.attach(right)
      local first_binding, second_binding = first.binding(left), second.binding(right)
      fake.expect(first.maps, { first_binding })
      fake.expect(second.maps, { second_binding })

      vim.lsp.buf_detach_client(left, first_client.id)
      fake.settle()
      fake.expect(first.maps, { first_binding, "{}" })
      vim.cmd.write()
      fake.settle()

      return { first.maps, second.maps, first_binding, second_binding }
    end))

    t.eq({ first_binding, "{}" }, first)
    t.eq({ second_binding }, second)
  end)
end)
