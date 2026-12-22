local text = require("pantry.ansible.present.text")
local words = require("pantry.ansible.present.run")

local M = {}

M.ended = function(run)
  local text = ("ansible %s %s  %s"):format(words.title(run), words.ended(run), words.clock(run.duration))
  return text, run.result == "done" and vim.log.levels.INFO or vim.log.levels.WARN
end

M.waiting = function(run, key)
  return ("ansible %s waits for a password. %s shows it."):format(words.title(run), key)
end

M.still_going = function(run)
  return ("ansible: #%d %s is still going."):format(run.id, run.name)
end

M.fit = function(message, width)
  return text.clip(message, width)
end

local CANNOT_RUN = {
  no_yamlect = "%s is not named Ansible. Turn on the yamlect jar so that it names Ansible files.",
  not_ansible = "yamlect did not name %s an Ansible file.",
  not_runnable = "%s is not a playbook or a file of a role, so it cannot run alone.",
}

M.cannot_run = function(problem, name)
  return "ansible: " .. CANNOT_RUN[problem]:format(name)
end

M.unsaved = function(name)
  return ("ansible: could not save %s, so the run did not start."):format(name)
end

M.narrowed = function(spec)
  return ("ansible: %s ran with choices that are gone. Use the options screen."):format(spec.name)
end

M.edited = function(name)
  return ("ansible: %s changed since its tasks were chosen."):format(name)
end

M.no_run = function(root)
  return ("ansible: no run yet in %s"):format(root)
end
M.already_ended = function(run)
  return ("ansible: #%d %s already ended."):format(run.id, run.name)
end

return M
