local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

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

t.describe("ansible K", function()
  Helpers.new_child()

  t.it("K on a template line shows the template's path and first lines in a float, and keeps the cursor", function()
    local root = ansible.project({
      ["roles/web/tasks/main.yml"] = { "- template:", "    src: motd.j2", "    dest: /etc/motd" },
      ["roles/web/templates/motd.j2"] = { "Welcome to {{ inventory_hostname }}" },
    })
    ansible.setup()
    n.command("edit " .. root .. "/roles/web/tasks/main.yml")
    n.fn.cursor(2, 1)
    local window = n.api.nvim_get_current_win()

    n.feed("K")

    eq({ "**roles/web/templates/motd.j2**", "```", "Welcome to {{ inventory_hostname }}", "```" }, float_lines())
    eq(window, n.api.nvim_get_current_win())
  end)

  t.it("K where the jar has nothing to say runs the K mapping the buffer had before", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all", "  # nothing" } })
    n.exec_lua([[
      vim.api.nvim_create_autocmd("BufReadPost", {
        callback = function(event)
          vim.keymap.set("n", "K", function() _G.hovered = true end, { buffer = event.buf })
        end,
      })
    ]])
    ansible.setup()
    n.command("edit " .. root .. "/site.yml")
    n.fn.cursor(2, 4)

    n.feed("K")

    eq(true, n.exec_lua("return _G.hovered"))
  end)
end)
