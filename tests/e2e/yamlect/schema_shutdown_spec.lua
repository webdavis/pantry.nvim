local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect schema client shutdown", function()
  Helpers.new_child([[vim.cmd.filetype("on"); require("pantry.yamlect").setup()]])

  t.it("drops associations on shutdown and starts fresh on restart", function()
    local before, stopping, exited, restarted, binding = unpack(n.exec_lua(function()
      local fake = require("tests.e2e.yamlect.schema_server")
      local open = fake.workspace()
      local buf = open("deployment.yaml", { "apiVersion: apps/v1", "kind: Deployment", "metadata: {}" })
      local server = fake.new("yamlls", { hold_shutdown = true })
      local client = server.attach(buf)
      local initial = #server.maps

      vim.cmd("Yamlect set yaml")
      client:stop()
      fake.settle()
      local while_stopping = #server.maps
      vim.cmd.Yamlect("reset")
      server.finish_shutdown(client)
      local after_exit = #server.maps

      local replacement = fake.new("yamlls")
      replacement.attach(buf)
      return { initial, while_stopping, after_exit, replacement.maps, replacement.binding(buf) }
    end))

    t.eq(1, before)
    t.eq(before, stopping)
    t.eq(before, exited)
    t.eq({ binding }, restarted)
  end)

  t.it("does not send a clear when yamlect is disabled during server shutdown", function()
    local before, stopped = unpack(n.exec_lua(function()
      local fake = require("tests.e2e.yamlect.schema_server")
      local open = fake.workspace()
      local buf = open("deployment.yaml", { "apiVersion: apps/v1", "kind: Deployment", "metadata: {}" })
      local server = fake.new("yamlls", { hold_shutdown = true })
      local client = server.attach(buf)
      local initial = #server.maps

      client:stop()
      require("pantry.yamlect").disable()
      server.finish_shutdown(client)
      return { initial, #server.maps }
    end))

    t.eq(1, before)
    t.eq(before, stopped)
  end)
end)
