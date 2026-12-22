local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local SLOW = { "sh", "-c", "echo 'TASK [Wait] ***'; sleep 30" }

-- Each float of the view by the file type of its buffer.
local floats = function()
  return n.exec_lua([[
    local found = {}
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      local config = vim.api.nvim_win_get_config(win)
      if config.relative ~= "" and not config.hide then
        local buf = vim.api.nvim_win_get_buf(win)
        found[vim.bo[buf].filetype] = {
          win = win,
          name = vim.api.nvim_buf_get_name(buf),
          listed = vim.bo[buf].buflisted,
          blend = vim.wo[win].winblend,
          buftype = vim.bo[buf].buftype,
          first = vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1],
          config = config,
        }
      end
    end
    return found
  ]])
end

local count = function()
  return vim.tbl_count(floats())
end

local start_slow_run = function(command)
  local root = ansible.project({ ["site.yml"] = { "- hosts: all" } })
  ansible.setup({ keys = { ["<leader>av"] = "view" }, command = command or SLOW })
  n.command("edit " .. root .. "/site.yml")
  n.command("Ansible run")
  return root
end

local wait_output = function(text)
  ansible.wait_for(
    "return vim.iter(vim.api.nvim_list_bufs()):any(function(buf) return table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), '\\n'):find(arg, 1, true) ~= nil end)",
    text
  )
end

t.describe("ansible run view", function()
  Helpers.new_child()

  t.it("view shows the run's terminal on the left of the list of runs, in one frame, focused in normal mode", function()
    start_slow_run()

    Helpers.type_keys("<Bslash>av")

    local shown = floats()
    eq(
      { "pantry-ansible-header", "pantry-ansible-output", "pantry-ansible-runs", "pantry-ansible-view" },
      vim.fn.sort(vim.tbl_keys(shown))
    )
    eq("terminal", shown["pantry-ansible-output"].buftype)
    t.matches("^starting%s+00:0%d$", shown["pantry-ansible-header"].first)
    eq(" Runs               1/1 ", shown["pantry-ansible-runs"].first)
    local output, list = shown["pantry-ansible-output"].config, shown["pantry-ansible-runs"].config
    eq(true, list.col > output.col + output.width)
    eq({ "terminal", "nt" }, { n.api.nvim_get_option_value("buftype", { buf = 0 }), n.api.nvim_get_mode().mode })
  end)

  t.it("the frame has the user's border, or rounded, the run as its title and the keys as its footer", function()
    start_slow_run()
    Helpers.type_keys("<Bslash>av")
    local rounded = floats()["pantry-ansible-view"].config
    Helpers.type_keys("q")
    n.command("set winborder=double")

    Helpers.type_keys("<Bslash>av")

    local double = floats()["pantry-ansible-view"].config
    eq({ "╭", "═" }, { rounded.border[1], double.border[2] })
    eq({ " Ansible · #1 site.yml ", "PantryAnsibleHeading" }, rounded.title[1])
    eq("left", rounded.title_pos)
    t.matches(
      "Tab runs.*%? keys.*q hide",
      table.concat(vim.tbl_map(function(chunk)
        return chunk[1]
      end, rounded.footer))
    )
    eq({ "Tab", "PantryAnsibleKey" }, rounded.footer[2])
  end)

  t.it("? shows input and stop keys without leaving the terminal and toggles back", function()
    start_slow_run()
    n.command("Ansible view")
    local output = n.api.nvim_get_current_win()

    Helpers.type_keys("?")
    local help = floats()["pantry-ansible-header"].first
    Helpers.type_keys("?")

    t.matches("i type", help)
    eq(output, n.api.nvim_get_current_win())
    t.matches("^starting", floats()["pantry-ansible-header"].first)
  end)

  t.it("each buffer of the view has a name of its own, is not listed and is opaque", function()
    start_slow_run()

    Helpers.type_keys("<Bslash>av")

    local shown = floats()
    eq(
      {
        ["pantry-ansible-header"] = { "ansible://view/header", false, 0 },
        ["pantry-ansible-output"] = { "ansible://run/1", false, 0 },
        ["pantry-ansible-runs"] = { "ansible://runs", false, 0 },
        ["pantry-ansible-view"] = { "ansible://view", false, 0 },
      },
      vim.tbl_map(function(float)
        return { float.name, float.listed, float.blend }
      end, shown)
    )
    eq(
      0,
      n.exec_lua(
        "return #vim.tbl_filter(function(buf) return vim.api.nvim_buf_get_name(buf):find('^term://') end, vim.api.nvim_list_bufs())"
      )
    )
  end)

  t.it("a standard PLAY RECAP host fits the terminal at 160 columns", function()
    n.command("set columns=160 lines=45")
    start_slow_run()
    n.command("Ansible view")

    local recap =
      "alpha                      : ok=10   changed=1    unreachable=0    failed=0    skipped=2    rescued=0    ignored=0   "
    eq(true, n.api.nvim_win_get_width(0) >= #recap)
  end)

  t.it("the run's terminal is as wide as the output pane, also for a run started after a resize", function()
    local command = { "sh", "-c", "stty size; sleep 30" }
    local root = start_slow_run(command)
    ansible.wait_for("return vim.api.nvim_buf_get_lines(vim.fn.bufnr('ansible://run/1'), 0, 1, false)[1] ~= ''")
    n.command("Ansible view")
    local first = n.exec_lua("return { vim.api.nvim_win_get_width(0), vim.api.nvim_win_get_height(0) }")
    local said = n.exec_lua("return vim.fn.getline(1)")
    n.command("Ansible view")
    n.command("set columns=140 lines=40")
    n.command("edit " .. root .. "/site.yml")
    n.command("Ansible run")
    ansible.wait_for("return vim.api.nvim_buf_get_lines(vim.fn.bufnr('ansible://run/2'), 0, 1, false)[1] ~= ''")

    n.command("Ansible view")

    eq(("%d %d"):format(first[2], first[1]), said)
    eq(
      n.exec_lua("return vim.api.nvim_win_get_height(0) .. ' ' .. vim.api.nvim_win_get_width(0)"),
      n.exec_lua("return vim.api.nvim_buf_get_lines(vim.fn.bufnr('ansible://run/2'), 0, 1, false)[1]")
    )
  end)

  t.it("a plugin that wraps vim.fn.jobstart does not take the run's terminal", function()
    n.exec_lua("vim.fn.jobstart = function() error('wrapped') end")

    start_slow_run()

    eq({}, ansible.notices())
    eq("terminal", n.exec_lua("return vim.bo[vim.fn.bufnr('ansible://run/1')].buftype"))
  end)

  t.it("q hides the view, returns to the file and leaves the run going", function()
    local root = start_slow_run()
    Helpers.type_keys("<Bslash>av")

    Helpers.type_keys("q")

    eq({ 0, root .. "/site.yml" }, { count(), n.api.nvim_buf_get_name(0) })
    eq(false, n.exec_lua("return vim.wait(500, function() return #_G.notices > 0 end)"))
  end)

  t.it("going to another window hides the view, and :Ansible view shows and hides it", function()
    local root = start_slow_run()
    Helpers.type_keys("<Bslash>av")

    n.command("wincmd p")
    local after_leaving = count()
    n.command("Ansible view")
    local after_showing = count()
    n.command("Ansible view")

    eq({ 0, 4 }, { after_leaving, after_showing })
    eq({ 0, root .. "/site.yml" }, { count(), n.api.nvim_buf_get_name(0) })
  end)

  t.it("x in the view stops its run after the question, and the header says how it ended", function()
    start_slow_run()
    wait_output("TASK [Wait]")
    Helpers.type_keys("<Bslash>av")

    n.api.nvim_input("x")
    n.api.nvim_input("y<CR>")

    ansible.wait_notice("ansible #1 site.yml stopped")
    t.matches("^stopped", floats()["pantry-ansible-header"].first)
  end)

  t.it("view without any run says so", function()
    ansible.setup()

    n.command("Ansible view")

    eq({ "ansible: no run yet" }, ansible.notices())
  end)
end)
