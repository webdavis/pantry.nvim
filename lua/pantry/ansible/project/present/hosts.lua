local text = require("pantry.ansible.present.text")

local M = {}

local WIDE = 60

local LEGEND = {
  ssh = { "  j/k select   / find   Enter ssh   q close", " j/k move  / find  Enter ssh  q" },
  pick = { "  j/k select   / find   Enter use   q cancel", " j/k move  / find  Enter use  q" },
}

M.view = function(answer, width, purpose)
  local wide = width >= WIDE
  local pad = wide and "  " or " "
  local view = { body = {}, rows = {}, legend = LEGEND[purpose][wide and 1 or 2] }
  if not answer then
    view.title = pad .. "Hosts"
    view.body[1] = pad .. "Reading the inventory…"
    return view
  elseif not answer.ok then
    view.title = pad .. "Hosts"
    view.body = { pad .. "Ansible could not read the inventory:", pad .. text.clip(answer.problem, width - #pad) }
    return view
  end
  local hosts = answer.value.hosts
  view.title = ("%sHosts   %d %s"):format(pad, #hosts, #hosts == 1 and "host" or "hosts")
  local name_width = 0
  for _, host in ipairs(hosts) do
    name_width = math.max(name_width, text.width(host))
  end
  for _, host in ipairs(hosts) do
    local groups = table.concat(answer.value.members[host] or {}, ", ")
    local line = pad .. host
    if wide and groups ~= "" then
      line = line .. (" "):rep(name_width - text.width(host) + 3) .. groups
    end
    view.body[#view.body + 1] = text.clip(line, width)
    view.rows[#view.body] = host
  end
  if #hosts == 0 then
    view.body[1] = pad .. "The inventory has no hosts."
  end
  return view
end

M.connecting = function(host)
  return ("ansible: looking up how to reach %s"):format(host)
end

return M
