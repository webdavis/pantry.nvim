local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect explain schema", function()
  Helpers.new_child([[vim.cmd.filetype("on"); require("pantry.yamlect").setup()]])

  t.it("shows the schema only when it was sent to an attached client", function()
    local attached, detached = unpack(n.exec_lua(function()
      local fake = require("tests.e2e.yamlect.schema_server")
      local open = fake.workspace()
      local buf = open("deployment.yaml", { "# yamlect: kubernetes" })
      local server = fake.new("yamlls")
      local client = server.attach(buf)
      local message
      vim.notify = function(text)
        message = text
      end

      vim.cmd.Yamlect("explain")
      local attached = assert(message):match("\nSchema: ([^\n]+)")
      vim.lsp.buf_detach_client(buf, client.id)
      fake.settle()
      vim.cmd.Yamlect("explain")

      return { attached, assert(message):match("\nSchema: ([^\n]+)") or false }
    end))

    t.eq("kubernetes", attached)
    t.eq(false, detached)
  end)
end)
