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

local value_of = function(setting)
  return setting.type == "function" and "function" or vim.inspect(setting.default, { newline = " ", indent = "" })
end

local block_lines = function(settings, indent)
  local width = 0
  for _, setting in ipairs(settings) do
    width = math.max(width, #setting.path)
  end
  local lines = {}
  for _, setting in ipairs(settings) do
    local value = value_of(setting)
    local line = ("%s%-" .. width .. "s = %s"):format(indent, setting.path, value)
    vim.list_extend(lines, #line > WIDTH and { indent .. setting.path .. " =", indent .. "    " .. value } or { line })
  end
  return lines
end

local setting_lines = function(settings)
  local parents, blocks = {}, {}
  for _, setting in ipairs(settings) do
    local parent = setting.path:match("^(.*)%.[^.]+$") or ""
    if not blocks[parent] then
      parents[#parents + 1], blocks[parent] = parent, {}
    end
    table.insert(blocks[parent], setting)
  end
  local lines = block_lines(blocks[""] or {}, "")
  for _, parent in ipairs(parents) do
    if parent ~= "" then
      lines[#lines + 1] = #lines > 0 and "" or nil
      lines[#lines + 1] = parent
      vim.list_extend(lines, block_lines(blocks[parent], "  "))
    end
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
