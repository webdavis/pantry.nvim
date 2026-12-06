local yaml_glob = require("pantry.yamlect.builtin.yaml_glob")
local glob = vim.glob.to_lpeg
local workflow = yaml_glob("{.github,.gitea,.forgejo}/workflows/*")
local dependabot = yaml_glob(".github/dependabot")
local action = yaml_glob("**/action")
local github = glob(".github/**")
local chart = glob("Chart.yaml")
local values = yaml_glob("values*")
local templates = glob("templates/**")

local ansible_strong = {
  { glob("**/roles/*/templates/**"), "yaml" },
  { glob("**/roles/*/tasks/**"), "ansible.tasks" },
  { glob("**/roles/*/handlers/**"), "ansible.handlers" },
  { glob("**/roles/*/{vars,defaults}/**"), "ansible.vars" },
  { glob("**/{group_vars,host_vars}/**"), "ansible.vars" },
  { yaml_glob("**/roles/*/meta/main"), "ansible.meta" },
  { glob("**/playbooks/*"), "ansible.playbook" },
  { yaml_glob("**/*playbook*"), "ansible.playbook" },
  { glob("**/rulebooks/*"), "ansible.rulebook" },
  { glob("galaxy.yml"), "ansible.galaxy" },
}

local ansible_weak = {
  { glob("**/tasks/**"), "ansible.tasks" },
  { glob("**/handlers/*"), "ansible.handlers" },
  { glob("**/{vars,defaults}/**"), "ansible.vars" },
  { yaml_glob("**/meta/main"), "ansible.meta" },
  { yaml_glob("**/requirements"), "ansible.requirements" },
  { yaml_glob("{inventory,hosts}"), "ansible.inventory" },
  { glob("**/inventory/**"), "ansible.inventory" },
}

local file_names = {
  { yaml_glob("**/{.gitlab-ci,*.gitlab-ci}") + glob(".gitlab/ci/*"), "gitlab" },
  { yaml_glob("**/{compose,docker-compose}{,.?*}"), "docker-compose" },
  { yaml_glob("**/kustomization"), "yaml" },
  { yaml_glob("**/{openapi,*.openapi}"), "openapi" },
  { yaml_glob("**/{cloudformation,*.cf,*.sam}"), "cloudformation" },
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
