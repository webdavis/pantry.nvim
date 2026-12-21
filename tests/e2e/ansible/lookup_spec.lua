local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local open_playbook = function()
  local root = ansible.project({
    ["site.yml"] = { "- hosts: localhost", "  tasks:", "    - name: Read notes.txt", "      package: fail2ban" },
    ["notes.txt"] = { "notes" },
  })
  ansible.setup()
  n.command("edit " .. root .. "/site.yml")
  return root
end

t.describe("ansible gf and K", function()
  Helpers.new_child()

  t.it("an earlier <expr> mapping of gf or K still runs the keys it returns", function()
    n.exec_lua([[
      vim.keymap.set("n", "gf", function()
        return "G0"
      end, { expr = true })
      vim.cmd([=[nnoremap <expr> K "gg"]=])
    ]])
    open_playbook()

    Helpers.type_keys("gf")
    local after_gf = n.api.nvim_win_get_cursor(0)[1]
    Helpers.type_keys("K")

    eq({ 4, 1 }, { after_gf, n.api.nvim_win_get_cursor(0)[1] })
  end)

  t.it("gf where the jar has nothing to say opens the file under the cursor, as Neovim does", function()
    local root = open_playbook()
    n.api.nvim_win_set_cursor(0, { 3, 22 })

    Helpers.type_keys("gf")

    ansible.wait_for("return vim.api.nvim_buf_get_name(0) == arg", root .. "/notes.txt")
  end)

  t.it("K where the jar has nothing to say asks the language server", function()
    open_playbook()
    n.exec_lua([[
      _G.hovered = false
      vim.lsp.start({
        name = "probe",
        cmd = function()
          return {
            request = function(method, _, callback)
              if method == "initialize" then
                callback(nil, { capabilities = { hoverProvider = true } })
              elseif method == "textDocument/hover" then
                _G.hovered = true
                callback(nil, { contents = { kind = "plaintext", value = "probe" } })
              end
              return true, 1
            end,
            notify = function()
              return true
            end,
            is_closing = function()
              return false
            end,
            terminate = function() end,
          }
        end,
      })
    ]])
    ansible.wait_for("return #vim.lsp.get_clients({ bufnr = 0, method = 'textDocument/hover' }) > 0")
    n.api.nvim_win_set_cursor(0, { 4, 18 })

    Helpers.type_keys("K")

    ansible.wait_for("return _G.hovered")
  end)

  t.it("K without a language server looks the word up as Neovim does", function()
    open_playbook()
    n.exec_lua([[
      vim.api.nvim_create_user_command("Probe", function(call) _G.looked = call.args end, { nargs = 1 })
      vim.o.keywordprg = ":Probe"
    ]])
    n.api.nvim_win_set_cursor(0, { 4, 18 })

    Helpers.type_keys("K")

    ansible.wait_for("return _G.looked ~= nil")
    eq("fail2ban", n.exec_lua("return _G.looked"))
  end)
end)
