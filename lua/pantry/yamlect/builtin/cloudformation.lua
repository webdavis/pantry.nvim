local line_value = require("pantry.yamlect.builtin.line_value")
local transform_list = line_value.flow("[", "]")

local names_serverless = function(value)
  return value and (value == "AWS::Serverless" or value:find("^AWS::Serverless%-%d%d%d%d%-%d%d%-%d%d$"))
end

local serverless_transform = function(lines, row)
  local value, quoted = line_value.top_level(lines, row, "Transform:")
  if names_serverless(value) then
    return true
  end
  local entries = value and not quoted and transform_list:match(value)
  if entries then
    for _, item in ipairs(entries) do
      if names_serverless(line_value.scalar(item)) then
        return true
      end
    end
  end
end

return function(lines)
  local section
  for row, line in ipairs(lines) do
    if line:find("^AWSTemplateFormatVersion:") then
      return "cloudformation"
    elseif line:find("^Transform:") then
      if serverless_transform(lines, row) then
        return "cloudformation"
      end
      section = "transform"
    elseif line:find("^Resources:") then
      section = "resources"
    elseif section == "transform" and line:find("^%s*%- ") then
      if names_serverless(line_value.scalar(line:match("^%s*%- (.*)"))) then
        return "cloudformation"
      end
    elseif line:find("^[^%s#]") then
      section = nil
    elseif section == "resources" then
      local namespace = line:match([[^%s+Type:%s*['"]?(%a+)::]])
      if namespace == "AWS" or namespace == "Custom" or namespace == "Alexa" then
        return "cloudformation"
      end
    end
  end
end
