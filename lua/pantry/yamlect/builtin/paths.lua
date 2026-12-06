local glob = vim.glob.to_lpeg
local workflow = glob("{.github,.gitea,.forgejo}/workflows/*.{yml,yaml}")
local dependabot = glob(".github/dependabot.{yml,yaml}")
local action = glob("**/action.{yml,yaml}")
local github = glob(".github/**")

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

return function(file)
  return detect_github(file.path, file.lines)
end
