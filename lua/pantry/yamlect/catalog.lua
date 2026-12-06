local M = {}

local builtin = {
  ["ansible.galaxy"] = "yaml.ansible",
  ["ansible.handlers"] = "yaml.ansible",
  ["ansible.inventory"] = "yaml.ansible",
  ["ansible.meta"] = "yaml.ansible",
  ["ansible.playbook"] = "yaml.ansible",
  ["ansible.requirements"] = "yaml.ansible",
  ["ansible.rulebook"] = "yaml.ansible",
  ["ansible.tasks"] = "yaml.ansible",
  ["ansible.vars"] = "yaml.ansible",
  cloudformation = "yaml",
  ["docker-compose"] = "yaml.docker-compose",
  ["github.action"] = "yaml",
  ["github.dependabot"] = "yaml",
  ["github.workflow"] = "yaml",
  gitlab = "yaml.gitlab",
  ["helm.chart"] = "yaml",
  ["helm.template"] = "helm",
  ["helm.values"] = "yaml.helm-values",
  kubernetes = "yaml",
  openapi = "yaml",
  yaml = "yaml",
}

M.new = function()
  return {
    filetype = function(_, name)
      return builtin[name]
    end,
  }
end

return M
