local line_value = require("pantry.yamlect.builtin.line_value")

local excluded_groups = {
  ["kustomize.config.k8s.io"] = true,
  ["kind.x-k8s.io"] = true,
  ["backstage.io"] = true,
  skaffold = true,
  ["eksctl.io"] = true,
  ["k3d.io"] = true,
}

return function(lines)
  local supported_api, kind, metadata
  for row, line in ipairs(lines) do
    if line:find("^%-%-%-%f[%s%z]") or line:find("^%.%.%.%f[%s%z]") then
      supported_api, kind, metadata = nil, nil, nil
    end
    local version = line_value.top_level(lines, row, "apiVersion:")
    if version then
      local group = version:match("^([^/]+)/")
      supported_api = version:find("^[%w_.%-]+/?[%w_.%-]*$") and not excluded_groups[group]
    end
    kind = kind or line:find("^kind:")
    metadata = metadata or line:find("^metadata:")
    if supported_api and kind and metadata then
      return "kubernetes"
    end
  end
end
