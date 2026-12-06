local top_level = require("pantry.yamlect.builtin.line_value").top_level

return function(lines)
  for row in ipairs(lines) do
    local openapi = top_level(lines, row, "openapi:")
    if openapi and vim.startswith(openapi, "3") then
      return 3
    end
    local swagger = top_level(lines, row, "swagger:")
    if swagger and vim.startswith(swagger, "2") then
      return 2
    end
  end
end
