local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local checked = function(columns, command)
  local root = ansible.project({ ["jail.local"] = { "[DEFAULT]", "bantime = 10m" } })
  vim.fn.writefile(
    ansible.playbook({
      "- name: Configure the jail",
      "  copy:",
      '    content: "[DEFAULT]\\nbantime = 1h\\n"',
      "    dest: " .. root .. "/jail.local",
      "- name: Say hello",
      "  debug:",
      "    msg: hi",
    }),
    root .. "/site.yml"
  )
  n.command("set columns=" .. columns)
  ansible.setup({ command = command })
  n.command("edit " .. root .. "/site.yml")
  n.command("Ansible dry-run")
  ansible.wait_notice("ansible #1 site.yml dry run done")
  return root
end

local diff_windows = function()
  return n.exec_lua([[
    return vim.tbl_map(function(win)
      return {
        lines = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false),
        diff = vim.wo[win].diff,
        row = vim.api.nvim_win_get_position(win)[1],
      }
    end, vim.api.nvim_tabpage_list_wins(0))
  ]])
end

t.describe("ansible result diff", function()
  Helpers.new_child()

  t.it("d in the card of a dry run opens the host's change as a side by side diff in a new tab", function()
    local command = ansible.needs_ansible()
    local root = checked(80, command)
    n.command("6")
    Helpers.type_keys("K")

    Helpers.type_keys("d")

    local windows = diff_windows()
    eq({ 2, 2 }, { n.fn.tabpagenr("$"), #windows })
    eq({ { "[DEFAULT]", "bantime = 10m" }, true }, { windows[1].lines, windows[1].diff })
    eq({ { "[DEFAULT]", "bantime = 1h" }, true }, { windows[2].lines, windows[2].diff })
    eq(windows[1].row, windows[2].row)
    eq({ "[DEFAULT]", "bantime = 10m" }, vim.fn.readfile(root .. "/jail.local"))
  end)

  t.it("a narrow editor stacks the two sides", function()
    local command = ansible.needs_ansible()
    checked(43, command)
    n.command("6")
    Helpers.type_keys("K")

    Helpers.type_keys("d")

    local windows = diff_windows()
    t.ok(windows[2].row > windows[1].row)
  end)

  t.it("q closes the diff tab and returns to the card", function()
    local command = ansible.needs_ansible()
    checked(80, command)
    n.command("6")
    Helpers.type_keys("K", "d")

    Helpers.type_keys("q")

    eq(1, n.fn.tabpagenr("$"))
    t.matches("^> localhost", n.exec_lua("return vim.api.nvim_buf_get_lines(0, 3, 4, false)[1]"))
    eq("editor", n.api.nvim_win_get_config(0).relative)
  end)

  t.it("q returns to the card when the diff's tab is the only one", function()
    local command = ansible.needs_ansible()
    checked(80, command)
    n.command("6")
    Helpers.type_keys("K", "d")
    n.command("tabonly")

    Helpers.type_keys("q")

    t.matches("^> localhost", n.exec_lua("return vim.api.nvim_buf_get_lines(0, 3, 4, false)[1]"))
    Helpers.type_keys("q")
    eq({ 1, 1, "site.yml" }, { n.fn.tabpagenr("$"), n.fn.winnr("$"), n.fn.expand("%:t") })
  end)

  t.it("q closes the only tab while the file shows in it and 'switchbuf' reuses windows", function()
    local command = ansible.needs_ansible()
    checked(80, command)
    n.command("set switchbuf=useopen")
    n.command("6")
    Helpers.type_keys("K", "d")
    n.command("tabonly | split #1 | wincmd p")
    local buffers = #n.api.nvim_list_bufs()

    Helpers.type_keys("q", "q")

    eq({ 1, 1, "site.yml" }, { n.fn.tabpagenr("$"), n.fn.winnr("$"), n.fn.expand("%:t") })
    eq({ false, "" }, n.exec_lua("return { vim.wo.diff, vim.wo.winbar }"))
    t.ok(#n.api.nvim_list_bufs() < buffers)
  end)

  t.it("d on a host with no diff says so", function()
    local command = ansible.needs_ansible()
    checked(80, command)
    n.command("10")
    Helpers.type_keys("K")

    Helpers.type_keys("d")

    eq("ansible: no diff reported for localhost.", ansible.notices()[2])
  end)
end)
