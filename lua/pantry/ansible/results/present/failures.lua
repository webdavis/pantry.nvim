local card = require("pantry.ansible.results.present.card")

local M = {}

M.title = function(run)
  return ("Ansible #%d %s · failures"):format(run.id, run.name)
end

M.items = function(failures)
  return vim.tbl_map(function(failure)
    local first = card.message(failure)[1]
    return {
      filename = failure.path,
      lnum = failure.line,
      text = first and failure.host .. ": " .. first or failure.host,
    }
  end, failures)
end

M.none = function(run)
  if not run then
    return "ansible: no run yet"
  end
  return ("ansible: #%d %s has no failures to list."):format(run.id, run.name)
end

return M
