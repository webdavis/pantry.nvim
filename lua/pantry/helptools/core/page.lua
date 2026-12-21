local readme_page = require("pantry.helptools.core.readme_page")

local WIDTH = 78

local section_of = function(plugin, title, rows, page)
  local tag = ("*%s-%s*"):format(plugin, title:lower())
  local taken = vim.iter(page):any(function(line)
    return line:find(tag, 1, true) ~= nil
  end)
  tag = taken and tag:sub(1, -2) .. "-list*" or tag
  local lines = { "", ("="):rep(WIDTH), title .. (" "):rep(WIDTH - #title - #tag) .. tag, "" }
  vim.list_extend(lines, rows)
  return lines
end

local command_lines = function(commands)
  return vim.tbl_map(function(command)
    return ":" .. command.name
  end, commands)
end

local setting_lines = function(settings)
  local lines = {}
  for _, setting in ipairs(settings) do
    local value = setting.type == "function" and "function"
      or vim.inspect(setting.default, { newline = " ", indent = "" })
    local line = ("%s = %s"):format(setting.path, value)
    vim.list_extend(lines, #line > WIDTH and { setting.path .. " =", "    " .. value } or { line })
  end
  return lines
end

local function_lines = function(functions)
  local lines = {}
  for i, row in ipairs(functions) do
    local call = ("%s(%s)"):format(row.name, row.args or "…")
    lines[#lines + 1] = i > 1 and "" or nil
    lines[#lines + 1] = call
    lines[#lines + 1] = row.note and "    " .. row.note or nil
  end
  return lines
end

local opening_of = function(ports, plugin)
  local author = ports.author(plugin)
  if author then
    return { ("*%s-reference.txt*  Commands and settings of |%s|"):format(plugin, author) }
  end
  local lines = readme_page({ plugin = plugin, markdown = ports.readme(plugin) })
  table.remove(lines)
  if lines[#lines] == "" then
    table.remove(lines)
  end
  return lines
end

return function(ports)
  return function(plugin)
    local lines = opening_of(ports, plugin)
    local commands = ports.commands(plugin)
    if #commands > 0 then
      vim.list_extend(lines, section_of(plugin, "Commands", command_lines(commands), lines))
    end
    local settings = ports.settings(plugin)
    if settings then
      vim.list_extend(lines, section_of(plugin, "Settings", setting_lines(settings), lines))
    end
    local functions = ports.functions(plugin)
    if #functions > 0 then
      vim.list_extend(lines, section_of(plugin, "Functions", function_lines(functions), lines))
    end
    vim.list_extend(lines, { "", "vim:tw=78:ts=8:ft=help:norl:" })
    return lines
  end
end
