local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local PLAYBOOK = ansible.playbook({
  "- name: Say hello",
  "  debug:",
  "    msg: hi",
  "- name: Write the motd",
  "  template:",
  "    src: motd.j2",
  "    dest: /nowhere/motd",
  "  when: false",
  "# nothing to look up",
})

local float_lines = function()
  return n.exec_lua([[
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_get_config(win).relative ~= "" then
        return vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)
      end
    end
    return {}
  ]])
end

local project = function()
  return ansible.project({ ["site.yml"] = PLAYBOOK, ["templates/motd.j2"] = { "Hello" } })
end

t.describe("ansible K", function()
  Helpers.new_child()

  t.it("opens the result card on a task with results, and the project's answer on a line without", function()
    local command = ansible.needs_ansible()
    local root = project()
    ansible.setup({ command = command })
    n.command("edit " .. root .. "/site.yml")
    n.command("Ansible run")
    ansible.wait_notice("ansible #1 site.yml done")

    n.command("6")
    Helpers.type_keys("K")
    local card = float_lines()[1]
    Helpers.type_keys("q")
    n.command("11")
    Helpers.type_keys("K")

    eq("  #1 site.yml   Say hello", card)
    eq("**templates/motd.j2**", float_lines()[1])
  end)

  t.it("runs the buffer's earlier K where neither results nor the project answer", function()
    local root = project()
    n.exec_lua([[
      vim.api.nvim_create_autocmd("BufReadPost", {
        callback = function(event)
          vim.keymap.set("n", "K", function() _G.looked = "mapping" end, { buffer = event.buf })
        end,
      })
    ]])
    ansible.setup()
    n.command("edit " .. root .. "/site.yml")
    n.fn.cursor(14, 7)

    Helpers.type_keys("K")

    eq("mapping", n.exec_lua("return _G.looked"))
  end)

  t.it("asks the language server for hover when the buffer had no K of its own", function()
    local root = project()
    ansible.setup()
    n.command("edit " .. root .. "/site.yml")
    n.exec_lua([[
      vim.lsp.start({
        name = "hover-test",
        cmd = function(dispatch)
          local id = 0
          return {
            request = function(method, _, reply)
              id = id + 1
              vim.schedule(function()
                if method == "initialize" then
                  reply(nil, { capabilities = { hoverProvider = true } })
                else
                  if method == "textDocument/hover" then
                    _G.looked = "hover"
                  end
                  reply(nil, nil)
                end
              end)
              return true, id
            end,
            notify = function() return true end,
            is_closing = function() return false end,
            terminate = function() dispatch.on_exit(0, 0) end,
          }
        end,
      })
      vim.wait(5000, function() return #vim.lsp.get_clients({ bufnr = 0, method = "textDocument/hover" }) > 0 end)
    ]])
    n.fn.cursor(14, 7)

    Helpers.type_keys("K")

    ansible.wait_for("return _G.looked == 'hover'")
  end)

  t.it("does Neovim's own K when nothing else answers", function()
    local root = project()
    ansible.setup()
    n.command("edit " .. root .. "/site.yml")
    n.command("command! -nargs=1 Look let g:looked = <q-args>")
    n.command("setlocal keywordprg=:Look")
    n.fn.cursor(14, 7)

    Helpers.type_keys("K")

    eq("nothing", n.exec_lua("return vim.g.looked"))
  end)
end)
