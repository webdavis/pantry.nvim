local owner_of = function(file, plugins)
  for at, plugin in ipairs(plugins) do
    if vim.startswith(file, plugin.dir .. "/") then
      return at
    end
  end
end

local row_of = function(record)
  local place = { path = record.file, line = record.line }
  return {
    name = record.name,
    desc = record.desc ~= "" and record.desc or nil,
    nargs = record.nargs,
    bang = record.bang,
    range = record.range or false,
    buffer = false,
    path = record.file,
    line = record.line,
    places = { place },
  }
end

return function(records, plugins)
  local groups = vim.tbl_map(function(plugin)
    return { plugin = plugin.plugin, rows = {} }
  end, plugins)
  local skipped = 0
  for _, record in ipairs(records) do
    local at = record.file and owner_of(record.file, plugins)
    if at then
      table.insert(groups[at].rows, row_of(record))
    elseif not record.file then
      skipped = skipped + 1
    end
  end
  for _, group in ipairs(groups) do
    table.sort(group.rows, function(a, b)
      return a.name < b.name
    end)
  end
  return { groups = groups, skipped = skipped }
end
