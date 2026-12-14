local t = require("test.testutil")
local complete = require("pantry.ansible.project.core.complete")
local p = require("tests.helpers.ansible_project")
local eq = t.eq

local PROJECT = {
  ["site.yml"] = table.concat({
    "- hosts: all",
    "  handlers:",
    "    - name: restart web",
    "      listen: web changed",
    '      command: "true"',
    "    - name: reload cache",
    '      command: "true"',
  }, "\n"),
}

local offered = function(lines, files)
  local row = #lines - 1
  local col = #lines[#lines]
  local found = complete.at(p.index(files or PROJECT), lines, row, col)
  if not found then
    return nil
  end
  return {
    found.col,
    vim.tbl_map(function(item)
      return item.word .. " " .. item.menu
    end, found.items),
  }
end

t.describe("ansible completion", function()
  t.before_each(p.needs_yaml)

  t.it("after notify, a handler name or listen topic, on the key's line or in its list", function()
    local inline = offered({ "- name: Install", "  notify: re" })
    local listed = offered({ "- name: Install", "  notify:", "    - " })
    local flow = offered({ "- name: Install", "  notify: [reload cache, web" })

    eq({
      { 10, { "reload cache handler", "restart web handler" } },
      { 6, { "reload cache handler", "restart web handler", "web changed handler" } },
      { 25, { "web changed handler" } },
    }, { inline, listed, flow })
  end)

  t.it("a line with no key it knows offers nothing", function()
    eq(nil, offered({ "- name: Install", "  debug: msg=hi" }))
  end)
end)
