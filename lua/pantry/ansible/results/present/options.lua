local text = require("pantry.ansible.present.text")

local M = {}

M.FIELDS = { "hosts", "tags", "vars", "verbosity", "check" }
M.KEYS = { hosts = "h", tags = "t", vars = "e", verbosity = "v", check = "d" }
M.HEAD = 3

local LABELS = { hosts = "Hosts", tags = "Tags", vars = "Extra vars", verbosity = "Verbosity", check = "Dry run" }

local hosts = function(form)
  local limit = form.options.limit
  if #limit == 0 then
    return form.kind == "role" and "none chosen" or "the play's hosts"
  end
  return #limit == 1 and limit[1] or ("%d hosts"):format(#limit)
end

local VALUES = {
  hosts = hosts,
  tags = function(form)
    return #form.options.tags > 0 and table.concat(form.options.tags, ", ") or "all"
  end,
  vars = function(form)
    local words = vim.tbl_map(function(entry)
      return entry.file and "@" .. entry.file or entry.key .. "=…"
    end, form.options.vars)
    return #words > 0 and table.concat(words, "  ") or "none"
  end,
  verbosity = function(form)
    return form.options.verbosity > 0 and "-" .. ("v"):rep(form.options.verbosity) or "normal"
  end,
  check = function(form)
    return form.options.check and "on · --check --diff, predicts changes only" or "off"
  end,
}

M.lines = function(form, width, wide)
  local margin = wide and "  " or " "
  local scope = form.kind == "role" and "Role " .. form.name or "Whole playbook"
  local lines = {
    text.clip(margin .. "Run options   " .. form.source, width),
    text.clip(margin .. scope, width),
    "",
  }
  for index, field in ipairs(M.FIELDS) do
    local marker = index == form.selected and "> " or "  "
    local label = ("%s %s"):format(M.KEYS[field], LABELS[field])
    lines[#lines + 1] = text.clip(marker .. label .. (" "):rep(14 - #label) .. VALUES[field](form), width)
  end
  local run = form.options.check and "R dry run" or "R run"
  lines[#lines + 1] = ""
  lines[#lines + 1] = text.clip(
    margin
      .. (
        wide and ("j/k select   Enter edit   %s   q cancel"):format(run) or ("j/k move  Enter edit  %s  q"):format(run)
      ),
    width
  )
  return lines
end

M.prompts = {
  tags = "Tags, separated by commas (empty for all): ",
  vars = "Extra vars, separated by spaces (@file or name=value): ",
}

M.literal = function(key)
  return ("Value of %s for this run: "):format(key)
end

M.bad_var = function(word)
  return ("ansible: %q is not @file or name=value."):format(word)
end

M.no_hosts = function()
  return "ansible: choose the hosts for the role first."
end

M.no_file = function(file)
  return ("ansible: the extra vars file %s does not exist."):format(file)
end

return M
