local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect schemas in yaml-language-server", function()
  Helpers.new_child([[vim.cmd.filetype("on"); require("pantry.yamlect").setup()]])

  t.it("keeps the server's schema associations in sync with its YAML buffers", function()
    local result = n.exec_lua(function()
      local notifications = {}
      local function cmd(dispatchers)
        local closing = false
        return {
          request = function(method, _, respond)
            if method == "initialize" then
              vim.schedule(function()
                respond(nil, { capabilities = { textDocumentSync = { openClose = true, change = 1 } } })
              end)
            elseif method == "shutdown" then
              vim.schedule(function()
                respond(nil, vim.NIL)
              end)
            end
            return true
          end,
          notify = function(method, params)
            if method == "json/schemaAssociations" then
              notifications[#notifications + 1] = vim.json.encode(params)
            elseif method == "exit" then
              closing = true
              dispatchers.on_exit(0, 0)
            end
            return true
          end,
          is_closing = function()
            return closing
          end,
          terminate = function()
            closing = true
          end,
        }
      end
      local root = vim.fn.tempname()
      vim.fn.mkdir(root .. "/.git", "p")
      vim.lsp.config("yamlls", { cmd = cmd, filetypes = { "yaml" }, root_markers = { ".git" } })
      vim.lsp.enable("yamlls")

      local function flush_scheduled()
        local settled = false
        vim.schedule(function()
          settled = true
        end)
        assert(vim.wait(500, function()
          return settled
        end))
      end

      local function open(name, lines)
        local path = root .. "/" .. name
        vim.fn.writefile(lines, path)
        vim.cmd.edit(vim.fn.fnameescape(path))
        local buf = vim.api.nvim_get_current_buf()
        local client
        assert(
          vim.wait(500, function()
            client = vim.lsp.get_clients({ name = "yamlls", bufnr = buf })[1]
            return client ~= nil
          end, 5),
          "yamlls did not attach"
        )
        flush_scheduled()
        return buf, client.id
      end

      open("plain.yaml", { "key: value" })
      local with_plain = #notifications
      local manifest = { "apiVersion: apps/v1", "kind: Deployment", "metadata: {}" }
      local deployment, client = open("deployment.yaml", manifest)
      local binding = vim.json.encode({ kubernetes = { vim.uri_from_bufnr(deployment) } })

      vim.cmd("Yamlect set yaml")
      flush_scheduled()
      vim.cmd("Yamlect reset")
      flush_scheduled()
      vim.cmd.write()
      flush_scheduled()
      vim.api.nvim_buf_set_lines(deployment, 0, -1, false, { "key: value" })
      vim.cmd.write()
      flush_scheduled()
      vim.api.nvim_buf_set_lines(deployment, 0, -1, false, manifest)
      vim.cmd.write()
      flush_scheduled()
      local yamlect = require("pantry.yamlect")
      yamlect.setup()
      flush_scheduled()
      vim.lsp.buf_detach_client(deployment, client)
      flush_scheduled()
      vim.lsp.buf_attach_client(deployment, client)
      flush_scheduled()
      vim.cmd.bwipeout()
      flush_scheduled()
      open("another.yaml", manifest)
      local another_binding = vim.json.encode({ kubernetes = { vim.uri_from_bufnr(0) } })
      yamlect.disable()

      return { with_plain, binding, another_binding, notifications }
    end)

    local binding, another_binding = result[2], result[3]
    t.eq(
      {
        0,
        binding,
        another_binding,
        { binding, "{}", binding, "{}", binding, "{}", binding, "{}", another_binding, "{}" },
      },
      result
    )
  end)
end)
