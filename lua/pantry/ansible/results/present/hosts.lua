local text = require("pantry.ansible.present.text")

local M = {}

M.HEAD = 2

M.lines = function(picker, width, wide)
  local margin = wide and "  " or " "
  local title = ("Hosts   %s   %d of %d selected"):format(picker.source, #picker.marked, #picker.hosts)
  if picker.filter ~= "" then
    title = title .. "   /" .. picker.filter
  end
  local lines = { text.clip(margin .. title, width), "" }
  if picker.problem then
    lines[#lines + 1] = text.clip(margin .. picker.problem, width)
  elseif not picker.loaded then
    lines[#lines + 1] = margin .. "Reading the inventory…"
  elseif #picker.shown == 0 then
    lines[#lines + 1] = margin .. "No host matches."
  end
  for index, host in ipairs(picker.shown) do
    local marker = index == picker.selected and "> " or "  "
    local mark = vim.tbl_contains(picker.marked, host.name) and "[x] " or "[ ] "
    local groups = wide and table.concat(host.groups, " ") or ""
    lines[#lines + 1] = text.clip(marker .. mark .. host.name .. (" "):rep(14 - text.width(host.name)) .. groups, width)
  end
  lines[#lines + 1] = ""
  lines[#lines + 1] = text.clip(
    margin
      .. (
        wide and "j/k select   Space toggle   / filter   Enter use   q cancel"
        or "j/k move  Space mark  / find  Enter use  q"
      ),
    width
  )
  return lines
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
