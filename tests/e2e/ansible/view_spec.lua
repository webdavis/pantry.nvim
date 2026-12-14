local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local SLOW = ansible.playbook({ "- name: Wait", "  command: sleep 30" })

local floats = function()
  return n.exec_lua([[
    local found = {}
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_get_config(win).relative ~= "" then
        local buf = vim.api.nvim_win_get_buf(win)
        found[#found + 1] = { buftype = vim.bo[buf].buftype, first = vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] }
      end
    end
    table.sort(found, function(a, b) return a.buftype .. a.first < b.buftype .. b.first end)
    return found
  ]])
end

local start_slow_run = function()
  local root = ansible.project({ ["site.yml"] = SLOW })
  ansible.setup({ keys = { ["<leader>av"] = "view" } })
  n.command("edit " .. root .. "/site.yml")
  n.command("Ansible run")
  return root
end

t.describe("ansible run view", function()
  Helpers.new_child()

  t.it(
    "view shows the run's terminal under its fixed lines, beside the list of runs, focused in normal mode",
    function()
      ansible.needs_ansible()
      start_slow_run()

      Helpers.type_keys("<Bslash>av")

      local shown = floats()
      eq(4, #shown)
      t.matches("^  #1  site%.yml  run  00:0%d$", shown[1].first)
      t.matches("^  i type", shown[2].first)
      eq(" 1 active  0 finished", shown[3].first)
      eq("terminal", shown[4].buftype)
      eq({ "terminal", "nt" }, { n.api.nvim_get_option_value("buftype", { buf = 0 }), n.api.nvim_get_mode().mode })
    end
  )

  t.it("q hides the view, returns to the file and leaves the run going", function()
    ansible.needs_ansible()
    local root = start_slow_run()
    Helpers.type_keys("<Bslash>av")

    Helpers.type_keys("q")

    eq({ {}, root .. "/site.yml" }, { floats(), n.api.nvim_buf_get_name(0) })
    eq(false, n.exec_lua("return vim.wait(500, function() return #_G.notices > 0 end)"))
  end)

  t.it("going to another window hides the view, and :Ansible view shows and hides it", function()
    ansible.needs_ansible()
    local root = start_slow_run()
    Helpers.type_keys("<Bslash>av")

    n.command("wincmd p")
    local after_leaving = floats()
    n.command("Ansible view")
    local after_showing = #floats()
    n.command("Ansible view")

    eq({ {}, 4 }, { after_leaving, after_showing })
    eq({ {}, root .. "/site.yml" }, { floats(), n.api.nvim_buf_get_name(0) })
  end)

  t.it("x in the view stops its run after the question, and the top line says how it ended", function()
    ansible.needs_ansible()
    start_slow_run()
    ansible.wait_for("return vim.iter(vim.api.nvim_list_bufs()):any(function(buf) " .. [[
      return table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n"):find("TASK %[Wait%]") ~= nil
    end)]])
    Helpers.type_keys("<Bslash>av")

    n.api.nvim_input("x")
    n.api.nvim_input("y<CR>")

    ansible.wait_notice("ansible #1 site.yml stopped")
    t.matches("stopped$", floats()[1].first)
  end)

  t.it("view without any run says so", function()
    ansible.setup()

    n.command("Ansible view")

    eq({ "ansible: no run yet" }, ansible.notices())
  end)
end)
