local style = require("pantry.ansible.present.style")
local text = require("pantry.ansible.present.text")

local M = {}

local WIDE = 60

local PURPOSES = {
  ssh = { title = "Hosts to open ssh to", enter = "ssh" },
  evaluate = { title = "Hosts to evaluate on", enter = "evaluate" },
  preview = { title = "Hosts to render for", enter = "render" },
}

-- A picker of the inventory's hosts: its title says what the pick is for, its legend goes in the frame's footer.
M.view = function(answer, width, purpose)
  local wide = width >= WIDE
  local words = PURPOSES[purpose]
  local keys = wide and { { "j/k", "select" }, { "/", "find" }, { "Enter", words.enter }, { "q", "close" } }
    or { { "j/k", "move" }, { "/", "find" }, { "Enter", words.enter }, { "q", "close" } }
  local view = { body = {}, rows = {}, legend = style.legend(keys, "FloatFooter"), title = " " .. words.title .. " " }
  if not answer then
    view.body[1] = { { " Reading the inventory…", style.DIM } }
    return view
  elseif not answer.ok then
    view.body =
      { " Ansible could not read the inventory:", { { text.clip(" " .. answer.problem, width), style.FAILED } } }
    return view
  end
  local hosts = answer.value.hosts
  view.title = (" %s · %d %s "):format(words.title, #hosts, #hosts == 1 and "host" or "hosts")
  local name_width = 0
  for _, host in ipairs(hosts) do
    name_width = math.max(name_width, text.width(host))
  end
  for _, host in ipairs(hosts) do
    local groups = table.concat(answer.value.members[host] or {}, ", ")
    local line = { { " " .. host } }
    if wide and groups ~= "" then
      line[2] = { (" "):rep(name_width - text.width(host) + 3) .. groups, style.DIM }
    end
    view.body[#view.body + 1] = text.clip_chunks(line, width)
    view.rows[#view.body] = host
  end
  if #hosts == 0 then
    view.body[1] = { { " The inventory has no hosts.", style.DIM } }
  end
  return view
end

M.connecting = function(host)
  return ("ansible: looking up how to reach %s"):format(host)
end

return M
