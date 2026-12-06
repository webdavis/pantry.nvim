local yaml_glob = require("pantry.yamlect.builtin.yaml_glob")
local glob = vim.glob.to_lpeg
local workflow = "{.github,.gitea,.forgejo}/workflows/*"
local dependabot = ".github/dependabot"
local action = "**/action"
local github = ".github/**"
local chart = "Chart.yaml"
local values = "values*"
local templates = "templates/**"

local match_workflow = yaml_glob(workflow)
local match_dependabot = yaml_glob(dependabot)
local match_action = yaml_glob(action)
local match_github = glob(github)
local match_values = yaml_glob(values)
local match_templates = glob(templates)

local ansible_strong = {
  { "**/roles/*/templates/**", "yaml" },
  { "**/roles/*/tasks/**", "ansible.tasks" },
  { "**/roles/*/handlers/**", "ansible.handlers" },
  { "**/roles/*/{vars,defaults}/**", "ansible.vars" },
  { "**/{group_vars,host_vars}/**", "ansible.vars" },
  { "**/roles/*/meta/main", "ansible.meta", yaml_glob },
  { "**/playbooks/*", "ansible.playbook" },
  { "**/*playbook*", "ansible.playbook", yaml_glob },
  { "**/rulebooks/*", "ansible.rulebook" },
  { "galaxy.yml", "ansible.galaxy" },
}

local ansible_weak = {
  { "**/tasks/**", "ansible.tasks" },
  { "**/handlers/*", "ansible.handlers" },
  { "**/{vars,defaults}/**", "ansible.vars" },
  { "**/meta/main", "ansible.meta", yaml_glob },
  { "**/requirements", "ansible.requirements", yaml_glob },
  { "{inventory,hosts}", "ansible.inventory", yaml_glob },
  { "**/inventory/**", "ansible.inventory" },
}

local file_names = {
  { "**/{.gitlab-ci,*.gitlab-ci}", "gitlab", yaml_glob },
  { ".gitlab/ci/*", "gitlab" },
  { "**/{compose,docker-compose}{,.?*}", "docker-compose", yaml_glob },
  { "**/kustomization", "yaml", yaml_glob },
  { "**/{openapi,*.openapi}", "openapi", yaml_glob },
  { "**/{cloudformation,*.cf,*.sam}", "cloudformation", yaml_glob },
}

for _, rules in ipairs({ ansible_strong, ansible_weak, file_names }) do
  for _, rule in ipairs(rules) do
    rule[3] = (rule[3] or glob)(rule[1])
  end
end

local detect_github = function(file)
  local path = file.path
  if match_workflow:match(path) then
    return "github.workflow", workflow
  end
  if match_dependabot:match(path) then
    return "github.dependabot", dependabot
  end
  if file.lines and match_action:match(path) then
    for _, line in ipairs(file.lines) do
      if line:find("^runs:") then
        return "github.action", action .. " with runs"
      end
    end
  end
  if match_github:match(path) then
    return "yaml", github
  end
end

local detect_helm = function(file)
  local path, chart_root = file.path, file.chart_root
  if not chart_root then
    return nil
  end
  local relative = chart_root == "." and path or path:sub(#chart_root + 2)
  if relative == chart then
    return "helm.chart", chart
  end
  if match_values:match(relative) then
    return "helm.values", values
  end
  if match_templates:match(relative) then
    return "helm.template", templates
  end
end

local first_match = function(path, rules)
  for _, rule in ipairs(rules) do
    if rule[3]:match(path) then
      return rule[2], rule[1]
    end
  end
end

local detect_ansible = function(file)
  local name, rule = first_match(file.path, ansible_strong)
  if name then
    return name, rule
  end
  if file.ansible_project then
    return first_match(file.path, ansible_weak)
  end
end

local path_detectors = { detect_github, detect_helm, detect_ansible }

return function(file)
  for _, detect in ipairs(path_detectors) do
    local name, rule = detect(file)
    if name then
      return name, rule
    end
  end
  return first_match(file.path, file_names)
end
