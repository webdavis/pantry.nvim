local style = require("pantry.ansible.present.style")
local text = require("pantry.ansible.present.text")

local M = {}

M.HEAD = 0

-- The picker's lines, the keys for its footer and its title, which says what the hosts are for.
M.lines = function(picker, width, wide)
  local title = (" Hosts for %s · %d of %d marked"):format(picker.source, #picker.marked, #picker.hosts)
  if picker.filter ~= "" then
    title = title .. " · /" .. picker.filter
  end
  local lines = {}
  if picker.problem then
    lines[1] = text.clip(" " .. picker.problem, width)
  elseif not picker.loaded then
    lines[1] = { { " Reading the inventory…", style.DIM } }
  elseif #picker.shown == 0 then
    lines[1] = { { " No host matches.", style.DIM } }
  end
  for index, host in ipairs(picker.shown) do
    local marked = vim.tbl_contains(picker.marked, host.name)
    local groups = wide and table.concat(host.groups, " ") or ""
    lines[#lines + 1] = text.clip_chunks({
      style.marker(index == picker.selected),
      { marked and "[x] " or "[ ] ", marked and style.OK or nil },
      { host.name .. (" "):rep(14 - text.width(host.name)), index == picker.selected and style.HEADING or nil },
      { groups, style.DIM },
    }, width)
  end
  local keys = wide
      and { { "j/k", "select" }, { "Space", "mark" }, { "/", "filter" }, { "Enter", "use" }, { "q", "cancel" } }
    or { { "Space", "mark" }, { "/", "find" }, { "Enter", "use" }, { "q", "close" } }
  return lines, style.legend(keys, wide and "   " or "  "), title .. " "
end

M.filter_prompt = "Filter hosts and groups: "

M.none_marked = function()
  return "ansible: mark at least one host with Space."
end

M.UNTRUSTED = "its folder is not trusted. Open the picker again to be asked again."

M.unreadable = function(problem)
  return "Could not read the inventory: " .. problem
end

M.health = function(argv, found)
  local command = table.concat(argv, " ")
  if found then
    return { "ok", ("the host list reads the inventory with %s"):format(command) }
  end
  return { "warn", ("the host list needs %s, which is not installed"):format(command) }
end

return M
