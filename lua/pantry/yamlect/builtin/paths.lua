local glob = vim.glob.to_lpeg
local workflow = glob("{.github,.gitea,.forgejo}/workflows/*.{yml,yaml}")
local dependabot = glob(".github/dependabot.{yml,yaml}")
local action = glob("**/action.{yml,yaml}")
local github = glob(".github/**")
local chart = glob("Chart.yaml")
local values = glob("values*.{yml,yaml}")
local templates = glob("templates/**")

local detect_github = function(path, lines)
  if workflow:match(path) then
    return "github.workflow"
  end
  if dependabot:match(path) then
    return "github.dependabot"
  end
  if action:match(path) then
    for _, line in ipairs(lines) do
      if line:find("^runs:") then
        return "github.action"
      end
    end
  end
  if github:match(path) then
    return "yaml"
  end
end

local detect_helm = function(path, chart_root)
  if not chart_root then
    return nil
  end
  local relative = chart_root == "." and path or path:sub(#chart_root + 2)
  if chart:match(relative) then
    return "helm.chart"
  end
  if values:match(relative) then
    return "helm.values"
  end
  if templates:match(relative) then
    return "helm.template"
  end
end

return function(file)
  return detect_github(file.path, file.lines) or detect_helm(file.path, file.chart_root)
end
