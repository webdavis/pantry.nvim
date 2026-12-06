local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect re-detection", function()
  Helpers.new_child([[vim.cmd.filetype("on"); require("pantry.yamlect").setup()]])

  t.it("names a new playbook after the first save and Neovim swaps language servers", function()
    local result = n.exec_lua(function()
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
          notify = function(method)
            if method == "exit" then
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
      vim.lsp.config("fake_yaml", { cmd = cmd, filetypes = { "yaml" }, root_markers = { ".git" } })
      vim.lsp.config("fake_ansible", { cmd = cmd, filetypes = { "yaml.ansible" }, root_markers = { ".git" } })
      vim.lsp.enable({ "fake_yaml", "fake_ansible" })
      vim.cmd.edit(vim.fn.fnameescape(root .. "/new.yml"))
      local buf = vim.api.nvim_get_current_buf()
      local function attached_to(name)
        return #vim.lsp.get_clients({ bufnr = buf, name = name }) == 1
      end
      assert(
        vim.wait(500, function()
          return attached_to("fake_yaml")
        end, 5),
        "the YAML server did not attach"
      )

      vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "- hosts: all" })
      vim.cmd.write()
      assert(
        vim.wait(500, function()
          return attached_to("fake_ansible")
        end, 5),
        "the Ansible server did not attach"
      )

      return { vim.bo.filetype, vim.b.yamlect_type, attached_to("fake_yaml") }
    end)

    t.eq({ "yaml.ansible", "ansible.playbook", false }, result)
  end)

  t.it("leaves the user's explicit filetype in place on save", function()
    local result = n.exec_lua(function()
      vim.cmd.edit(vim.fn.fnameescape(vim.fn.tempname() .. ".yml"))
      vim.api.nvim_buf_set_lines(0, 0, -1, false, { "- hosts: all" })

      vim.cmd("set filetype=json")
      vim.cmd.write()

      return { vim.bo.filetype, vim.b.yamlect_type }
    end)

    t.eq({ "json" }, result)
  end)

  t.it("does not undo a modeline that sets the same filetype as the original decision", function()
    local result = n.exec_lua(function()
      local path = vim.fn.tempname() .. ".yml"
      vim.fn.writefile({ "# vim: set ft=yaml:", "key: value" }, path)
      vim.o.modeline = true
      vim.cmd.edit(vim.fn.fnameescape(path))

      vim.api.nvim_buf_set_lines(0, 1, -1, false, { "- hosts: all" })
      vim.cmd.write()

      return { vim.bo.filetype, vim.b.yamlect_type }
    end)

    t.eq({ "yaml" }, result)
  end)

  t.it("updates the dotted type on save without resetting an unchanged filetype", function()
    local result = n.exec_lua(function()
      vim.cmd.edit(vim.fn.fnameescape(vim.fn.tempname() .. ".yml"))
      local buf = vim.api.nvim_get_current_buf()
      local filetype_events = 0
      vim.api.nvim_create_autocmd("FileType", {
        callback = function()
          filetype_events = filetype_events + 1
        end,
      })
      vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "apiVersion: v1", "kind: Pod", "metadata: {}" })

      vim.cmd.write()

      return { vim.bo.filetype, vim.b.yamlect_type, filetype_events }
    end)

    t.eq({ "yaml", "kubernetes", 0 }, result)
  end)

  t.it("keeps the user's same-group write handler through setup and disable", function()
    local count = n.exec_lua(function()
      local yamlect = require("pantry.yamlect")
      local group = vim.api.nvim_create_augroup("pantry.yamlect", { clear = false })
      local saves = 0
      vim.api.nvim_create_autocmd("BufWritePost", {
        group = group,
        callback = function()
          saves = saves + 1
        end,
      })
      vim.cmd.edit(vim.fn.fnameescape(vim.fn.tempname() .. ".yml"))
      yamlect.setup()
      yamlect.disable()

      vim.cmd.write()

      return saves
    end)

    t.eq(1, count)
  end)

  t.it("uses the destination root when saving as a new name", function()
    local named = n.exec_lua(function()
      local root = vim.fn.tempname()
      vim.fn.mkdir(root .. "/from/.git", "p")
      vim.fn.mkdir(root .. "/to", "p")
      vim.fn.writefile({}, root .. "/to/.ansible-lint")
      root = vim.fn.resolve(root)
      require("pantry.yamlect").setup({
        rules = function(is)
          return {
            {
              glob = "site.yml",
              type = function(file)
                if file.root == root .. "/to" then
                  return is.ansible.playbook
                end
              end,
            },
          }
        end,
      })
      vim.cmd.edit(vim.fn.fnameescape(root .. "/from/site.yml"))
      assert(vim.b.yamlect_type == "yaml")

      vim.cmd.saveas(vim.fn.fnameescape(root .. "/to/site.yml"))

      return vim.b.yamlect_type
    end)

    t.eq("ansible.playbook", named)
  end)
end)
