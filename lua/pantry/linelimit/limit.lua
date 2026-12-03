local from_colorcolumn = function(settings)
  local first = vim.split(settings.colorcolumn, ",")[1]
  local column = tonumber(first)
  if not column then
    return nil
  end
  if first:match("^[+-]") then
    return settings.textwidth > 0 and settings.textwidth + column - 1 or nil
  end
  return column - 1
end

local from_textwidth = function(settings)
  return settings.textwidth > 0 and settings.textwidth or nil
end

local from_editorconfig = function(settings)
  return tonumber(settings.editorconfig_max)
end

local from_filetype = function(settings)
  return settings.filetype_limit
end

local sources = { from_colorcolumn, from_textwidth, from_editorconfig, from_filetype }

return function(settings)
  for _, source in ipairs(sources) do
    local found = source(settings)
    if found then
      return found
    end
  end
end
