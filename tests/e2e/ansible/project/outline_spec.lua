local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local open_outline = function()
  local root = ansible.project({
    ["site.yml"] = {
      "- name: Configure",
      "  hosts: all",
      "  gather_facts: false",
      "  tasks:",
      "    - import_tasks: tasks/users.yml",
      "    - name: Last",
      "      debug: msg=last",
    },
    ["tasks/users.yml"] = { "- name: Add users", "  user: name=bob" },
  })
  ansible.setup({ keys = { ["<leader>ai"] = "outline" } })
  n.command("edit " .. root .. "/site.yml")
  local source = n.api.nvim_get_current_win()
  Helpers.type_keys("<Bslash>ai")
  return root, source
end

t.describe("ansible outline", function()
  Helpers.new_child()

  t.it("the outline key lists the plan in a framed float with its title and legend in the border", function()
    open_outline()

    local lines = n.api.nvim_buf_get_lines(0, 0, -1, false)

    eq(
      { " Configure", "   Add users", "   Last" },
      vim.tbl_map(function(line)
        return line:match("^(%s*%S.-)%s%s%s") or line
      end, lines)
    )
    t.matches("users%.yml:1 $", lines[2])
    Helpers.type_keys("j")
    eq(
      { 1, " ›" },
      n.exec_lua([[
      local mark = vim.api.nvim_buf_get_extmarks(0, -1, 0, -1, { details = true, type = "sign" })[1]
      return mark and { mark[2], mark[4].sign_text }
    ]])
    )
    local config = n.api.nvim_win_get_config(0)
    eq({ " Outline · site.yml ", "ansible://outline" }, { config.title[1][1], n.api.nvim_buf_get_name(0) })
    t.matches(
      "Enter source",
      table.concat(vim.tbl_map(function(chunk)
        return chunk[1]
      end, config.footer))
    )
  end)

  t.it("Enter goes to the task's file and line, and closes the outline", function()
    local root, source = open_outline()

    Helpers.type_keys("j", "<CR>")

    eq({ source, root .. "/tasks/users.yml", 1 }, {
      n.api.nvim_get_current_win(),
      n.api.nvim_buf_get_name(0),
      n.api.nvim_win_get_cursor(0)[1],
    })
    eq(1, #n.api.nvim_list_wins())
  end)

  t.it("q closes the outline and puts the cursor back in the file", function()
    local _, source = open_outline()

    Helpers.type_keys("q")

    eq({ source, 1 }, { n.api.nvim_get_current_win(), #n.api.nvim_list_wins() })
  end)
end)
