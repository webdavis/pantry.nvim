local glob = vim.glob.to_lpeg
local workflow = glob("{.github,.gitea,.forgejo}/workflows/*.{yml,yaml}")
local dependabot = glob(".github/dependabot.{yml,yaml}")
local action = glob("**/action.{yml,yaml}")
local github = glob(".github/**")
local chart = glob("Chart.yaml")
local values = glob("values*.{yml,yaml}")
local templates = glob("templates/**")

local ansible_strong = {
  { glob("**/roles/*/templates/**"), "yaml" },
  { glob("**/roles/*/tasks/**"), "ansible.tasks" },
  { glob("**/roles/*/handlers/**"), "ansible.handlers" },
  { glob("**/roles/*/{vars,defaults}/**"), "ansible.vars" },
  { glob("**/{group_vars,host_vars}/**"), "ansible.vars" },
  { glob("**/roles/*/meta/main.{yml,yaml}"), "ansible.meta" },
  { glob("**/playbooks/*"), "ansible.playbook" },
  { glob("**/*playbook*.{yml,yaml}"), "ansible.playbook" },
  { glob("**/rulebooks/*"), "ansible.rulebook" },
  { glob("galaxy.yml"), "ansible.galaxy" },
}

local ansible_weak = {
  { glob("**/tasks/**"), "ansible.tasks" },
  { glob("**/handlers/*"), "ansible.handlers" },
  { glob("**/{vars,defaults}/**"), "ansible.vars" },
  { glob("**/meta/main.{yml,yaml}"), "ansible.meta" },
  { glob("**/requirements.{yml,yaml}"), "ansible.requirements" },
  { glob("{inventory,hosts}.{yml,yaml}"), "ansible.inventory" },
  { glob("**/inventory/**"), "ansible.inventory" },
}

local file_names = {
  { glob("**/{.gitlab-ci,*.gitlab-ci}.{yml,yaml}") + glob(".gitlab/ci/*"), "gitlab" },
  { glob("**/{compose,docker-compose}{,.?*}.{yml,yaml}"), "docker-compose" },
  { glob("**/kustomization.{yml,yaml}"), "yaml" },
  { glob("**/{openapi,*.openapi}.{yml,yaml}"), "openapi" },
}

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

local first_match = function(path, rules)
  for _, rule in ipairs(rules) do
    if rule[1]:match(path) then
      return rule[2]
    end
  end
end

local detect_ansible = function(path, ansible_project)
  local strong = first_match(path, ansible_strong)
  if strong then
    return strong
  end
  if ansible_project then
    return first_match(path, ansible_weak)
  end
end

return function(file)
  return detect_github(file.path, file.lines)
    or detect_helm(file.path, file.chart_root)
    or detect_ansible(file.path, file.ansible_project)
    or first_match(file.path, file_names)
end
