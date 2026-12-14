local M = {}

local MARKUP = {
  { "[COV]%(([^)]*)%)", "`%1`" },
  { "I%(([^)]*)%)", "*%1*" },
  { "B%(([^)]*)%)", "**%1**" },
  { "M%(([^)]*)%)", "`%1`" },
  { "[LR]%(([^,)]*),[^)]*%)", "%1" },
  { "U%(([^)]*)%)", "%1" },
}

local plain = function(text)
  text = type(text) == "table" and table.concat(text, " ") or tostring(text or "")
  for _, rule in ipairs(MARKUP) do
    text = text:gsub(rule[1], rule[2])
  end
  return text
end

local paragraphs = function(text)
  if type(text) == "table" then
    return vim.tbl_map(plain, text)
  end
  return { plain(text) }
end

local option_line = function(name, option)
  local facts = { option.type or "str" }
  if option.required then
    facts[#facts + 1] = "required"
  end
  if option.default ~= nil and option.default ~= vim.NIL then
    facts[#facts + 1] = "default " .. plain(vim.json.encode(option.default))
  end
  if type(option.choices) == "table" and vim.islist(option.choices) then
    facts[#facts + 1] = "one of " .. table.concat(vim.tbl_map(tostring, option.choices), ", ")
  end
  local description = paragraphs(option.description)[1] or ""
  return ("- **%s** (%s) %s"):format(name, table.concat(facts, ", "), description)
end

M.module = function(name, decoded)
  local entry = decoded and select(2, next(decoded))
  local doc = type(entry) == "table" and entry.doc
  if not doc then
    return { ("No docs for **%s**."):format(name) }
  end
  local lines = { ("**%s**  %s"):format(doc.plugin_name or doc.module or name, plain(doc.short_description)), "" }
  vim.list_extend(lines, paragraphs(doc.description))
  local options = vim.tbl_keys(doc.options or {})
  table.sort(options, function(a, b)
    local ra, rb = doc.options[a].required and 0 or 1, doc.options[b].required and 0 or 1
    return ra < rb or (ra == rb and a < b)
  end)
  if #options > 0 then
    vim.list_extend(lines, { "", "Options:" })
  end
  for _, option in ipairs(options) do
    lines[#lines + 1] = option_line(option, doc.options[option])
  end
  return lines
end

M.keyword = function(name, decoded)
  local entry = decoded and decoded[name]
  if type(entry) ~= "table" then
    return { ("No docs for **%s**."):format(name) }
  end
  local lines = { ("**%s**  keyword of %s"):format(name, table.concat(entry.applies_to or {}, ", ")), "" }
  vim.list_extend(lines, paragraphs(entry.description))
  if entry.type then
    lines[#lines + 1] = "Type: " .. entry.type
  end
  return lines
end

M.loading = function(what)
  return { ("Asking Ansible about **%s**…"):format(what) }
end

M.failed = function(what, problem)
  return { ("Ansible could not tell about **%s**:"):format(what), "", problem }
end

return M
