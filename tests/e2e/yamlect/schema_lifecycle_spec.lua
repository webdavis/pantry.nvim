local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect schema lifecycle", function()
  Helpers.new_child([[vim.cmd.filetype("on"); require("pantry.yamlect").setup()]])

  t.it("removes the binding on set yaml and restores it on reset", function()
    local binding, maps = unpack(n.exec_lua(function()
      local fake = require("tests.e2e.yamlect.schema_server")
      local open = fake.workspace()
      local buf = open("deployment.yaml", { "# yamlect: kubernetes" })
      local server = fake.new("yamlls")
      server.attach(buf)
      local binding = server.binding(buf)

      vim.cmd("Yamlect set yaml")
      fake.settle()
      fake.expect(server.maps, { binding, "{}" })
      vim.cmd.Yamlect("reset")
      fake.settle()

      return { binding, server.maps }
    end))

    t.eq({ binding, "{}", binding }, maps)
  end)

  t.it("changes schema on save only when the decision changed", function()
    local binding, maps = unpack(n.exec_lua(function()
      local fake = require("tests.e2e.yamlect.schema_server")
      local open = fake.workspace()
      local buf = open("deployment.yaml", { "key: value" })
      local server = fake.new("yamlls")
      server.attach(buf)

      vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "apiVersion: apps/v1", "kind: Deployment", "metadata: {}" })
      vim.cmd.write()
      fake.settle()
      local binding = server.binding(buf)
      fake.expect(server.maps, { binding })
      vim.cmd.write()
      fake.settle()

      return { binding, server.maps }
    end))

    t.eq({ binding }, maps)
  end)

  t.it("keeps unchanged bindings on setup and replaces a changed schema without clearing first", function()
    local before, after, maps = unpack(n.exec_lua(function()
      local fake = require("tests.e2e.yamlect.schema_server")
      local open = fake.workspace()
      local buf = open("deployment.yaml", { "# yamlect: kubernetes" })
      local server = fake.new("yamlls")
      server.attach(buf)
      local yamlect = require("pantry.yamlect")
      local old_binding = server.binding(buf)
      local schema = "https://example.com/deployment.schema.json"

      yamlect.setup()
      fake.settle()
      fake.expect(server.maps, { old_binding })
      yamlect.setup({ types = { kubernetes = { schema = schema } } })
      fake.settle()

      return { old_binding, server.binding(buf, schema), server.maps }
    end))

    t.eq({ before, after }, maps)
  end)

  for _, action in ipairs({ "detach", "wipe", "disable" }) do
    t.it("clears the binding on " .. action, function()
      local binding, maps = unpack(n.exec_lua(function(transition)
        local fake = require("tests.e2e.yamlect.schema_server")
        local open = fake.workspace()
        local buf = open("deployment.yaml", { "# yamlect: kubernetes" })
        local server = fake.new("yamlls")
        local client = server.attach(buf)
        local binding = server.binding(buf)
        local act = {
          detach = function()
            vim.lsp.buf_detach_client(buf, client.id)
          end,
          wipe = vim.cmd.bwipeout,
          disable = require("pantry.yamlect").disable,
        }

        act[transition]()
        fake.settle()

        return { binding, server.maps }
      end, action))

      t.eq({ binding, "{}" }, maps)
    end)
  end
end)

t.describe("yamlect schema support enabled after a buffer opened", function()
  Helpers.new_child([[vim.cmd.filetype("on")]])

  t.it("leaves an open file alone until explicitly named", function()
    local binding, maps = unpack(n.exec_lua(function()
      local fake = require("tests.e2e.yamlect.schema_server")
      local open = fake.workspace()
      local buf = open("deployment.yaml", { "# yamlect: kubernetes" })
      local server = fake.new("yamlls")
      server.attach(buf)

      require("pantry.yamlect").setup()
      fake.settle()
      fake.expect(vim.b[buf].yamlect_type, nil)
      fake.expect(server.maps, {})
      vim.cmd("Yamlect set kubernetes")
      fake.settle()

      return { server.binding(buf), server.maps }
    end))

    t.eq({ binding }, maps)
  end)
end)
