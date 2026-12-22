local style = require("pantry.ansible.present.style")
local text = require("pantry.ansible.present.text")

local M = {}

M.FIELDS = { "hosts", "tags", "vars", "verbosity", "check" }
M.KEYS = { hosts = "h", tags = "t", vars = "e", verbosity = "v", check = "d" }
M.HEAD = 2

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

-- The screen's lines, the keys for its footer and its title.
M.lines = function(form, width, wide)
  local scope = form.kind == "role" and "Role " .. form.name or "Whole playbook"
  local lines = { { { " " .. scope, style.DIM } }, "" }
  for index, field in ipairs(M.FIELDS) do
    local label = LABELS[field]
    lines[#lines + 1] = text.clip_chunks({
      style.marker(index == form.selected),
      { M.KEYS[field], style.KEY },
      { " " .. label .. (" "):rep(12 - #label), index == form.selected and style.HEADING or nil },
      { VALUES[field](form) },
    }, width)
  end
  local run = { "R", form.options.check and "dry run" or "run" }
  local keys = wide and { { "j/k", "select" }, { "Enter", "edit" }, run, { "q", "cancel" } }
    or { { "j/k", "move" }, { "Enter", "edit" }, run, { "q", "close" } }
  return lines, style.legend(keys), (" Run options · %s "):format(form.source)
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
