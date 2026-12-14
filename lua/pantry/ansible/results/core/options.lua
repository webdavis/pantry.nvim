local M = {}

M.MAX_VERBOSITY = 4

M.new = function()
  return { limit = {}, tags = {}, vars = {}, verbosity = 0, check = false }
end

M.args = function(options, kind)
  local args = {}
  if kind ~= "role" and #options.limit > 0 then
    vim.list_extend(args, { "--limit", table.concat(options.limit, ",") })
  end
  if #options.tags > 0 then
    vim.list_extend(args, { "--tags", table.concat(options.tags, ",") })
  end
  for _, entry in ipairs(options.vars) do
    vim.list_extend(args, { "-e", entry.file and "@" .. entry.file or entry.key .. "=" .. entry.value })
  end
  if options.verbosity > 0 then
    args[#args + 1] = "-" .. ("v"):rep(options.verbosity)
  end
  return args
end

M.apply = function(spec, options)
  local args = M.args(options, spec.kind)
  return vim.tbl_extend("force", spec, {
    mode = options.check and "check" or spec.mode,
    args = args,
    narrowed = #args > 0 or nil,
    typed = M.typed(options) or nil,
  })
end

M.typed = function(options)
  for _, entry in ipairs(options.vars) do
    if entry.key then
      return true
    end
  end
  return false
end

M.missing = function(options)
  for _, entry in ipairs(options.vars) do
    if entry.key and entry.value == nil then
      return entry.key
    end
  end
end

M.saved = function(options)
  return {
    limit = options.limit,
    tags = options.tags,
    vars = vim.tbl_map(function(entry)
      return entry.file and { file = entry.file } or { key = entry.key }
    end, options.vars),
    verbosity = options.verbosity,
    check = options.check,
  }
end

local is_words = function(value)
  return vim.islist(value)
    and vim.iter(value):all(function(word)
      return type(word) == "string" and word ~= ""
    end)
end

local is_entry = function(entry)
  return type(entry) == "table"
    and ((type(entry.file) == "string" and entry.key == nil) or (type(entry.key) == "string" and entry.file == nil))
end

M.restore = function(record)
  local options = M.new()
  if type(record) ~= "table" then
    return options
  end
  options.limit = is_words(record.limit) and record.limit or options.limit
  options.tags = is_words(record.tags) and record.tags or options.tags
  if vim.islist(record.vars) and vim.iter(record.vars):all(is_entry) then
    options.vars = vim.tbl_map(function(entry)
      return { file = entry.file, key = entry.key }
    end, record.vars)
  end
  local verbosity = record.verbosity
  if type(verbosity) == "number" and verbosity % 1 == 0 and verbosity >= 0 and verbosity <= M.MAX_VERBOSITY then
    options.verbosity = record.verbosity
  end
  options.check = record.check == true
  return options
end

M.words = function(text)
  local words = {}
  for word in text:gmatch("[^,%s]+") do
    words[#words + 1] = word
  end
  return words
end

M.parse_vars = function(text)
  local entries = {}
  for word in text:gmatch("%S+") do
    local file = word:match("^@(.+)$")
    local key, value = word:match("^([%a_][%w_]*)=(.*)$")
    if file then
      entries[#entries + 1] = { file = file }
    elseif key then
      entries[#entries + 1] = { key = key, value = value ~= "" and value or nil }
    else
      return nil, word
    end
  end
  return entries
end

M.vars_text = function(entries)
  return table.concat(
    vim.tbl_map(function(entry)
      return entry.file and "@" .. entry.file or entry.key .. "="
    end, entries),
    " "
  )
end

return M
