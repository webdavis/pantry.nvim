local M = {}

local BROKEN = {
  uv = "%s runs %s, but .venv/bin/ansible-playbook does not run. Run uv sync.",
  venv = "%s runs %s, which does not run. Install ansible-core in the .venv again.",
}

M.lines = function(facts)
  local command = table.concat(facts.argv, " ")
  local lines = {}
  if not facts.found then
    lines[1] = {
      "warn",
      ("%s runs %s, which is not installed. Install ansible-core, or set the command option."):format(
        facts.root,
        command
      ),
    }
  elseif facts.unchecked then
    lines[1] = {
      "info",
      ("%s runs %s. Its .venv/bin/ansible-playbook is not run to check it, as the folder is not trusted."):format(
        facts.root,
        command
      ),
    }
  elseif facts.managed and not facts.runnable then
    lines[1] = { "warn", BROKEN[facts.managed]:format(facts.root, command) }
  else
    lines[1] = { "ok", ("%s runs %s"):format(facts.root, command) }
  end
  if not facts.yamlect then
    lines[2] = {
      "warn",
      "yamlect is off, so no file is named Ansible. The keys do not attach and :Ansible run refuses.",
    }
  end
  return lines
end

return M
