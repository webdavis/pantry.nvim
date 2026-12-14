local M = {}

local set = function(list)
  local found = {}
  for _, word in ipairs(list) do
    found[word] = true
  end
  return found
end

M.TASK = set({
  "action",
  "any_errors_fatal",
  "args",
  "async",
  "become",
  "become_exe",
  "become_flags",
  "become_method",
  "become_user",
  "changed_when",
  "check_mode",
  "collections",
  "connection",
  "debugger",
  "delay",
  "delegate_facts",
  "delegate_to",
  "diff",
  "environment",
  "failed_when",
  "ignore_errors",
  "ignore_unreachable",
  "listen",
  "local_action",
  "loop",
  "loop_control",
  "module_defaults",
  "name",
  "no_log",
  "notify",
  "poll",
  "port",
  "register",
  "remote_user",
  "retries",
  "run_once",
  "tags",
  "throttle",
  "timeout",
  "until",
  "vars",
  "when",
  "block",
  "rescue",
  "always",
})

M.PLAY = set({
  "any_errors_fatal",
  "become",
  "become_exe",
  "become_flags",
  "become_method",
  "become_user",
  "check_mode",
  "collections",
  "connection",
  "debugger",
  "diff",
  "environment",
  "fact_path",
  "force_handlers",
  "gather_facts",
  "gather_subset",
  "gather_timeout",
  "handlers",
  "hosts",
  "ignore_errors",
  "ignore_unreachable",
  "max_fail_percentage",
  "module_defaults",
  "name",
  "no_log",
  "order",
  "port",
  "post_tasks",
  "pre_tasks",
  "remote_user",
  "roles",
  "run_once",
  "serial",
  "strategy",
  "tags",
  "tasks",
  "throttle",
  "timeout",
  "vars",
  "vars_files",
  "vars_prompt",
})

M.ROLE_ENTRY = set({
  "role",
  "name",
  "tags",
  "when",
  "vars",
  "become",
  "become_user",
  "become_method",
  "delegate_to",
  "environment",
  "no_log",
  "ignore_errors",
  "any_errors_fatal",
  "collections",
})

M.TASK_INCLUDES = set({ "include_tasks", "import_tasks" })

M.ROLE_INCLUDES = set({ "include_role", "import_role" })

local NESTED = set({ "block", "rescue", "always" })

-- Gives the pair of a task whose key names its module, which is the first key that is no keyword of a task.
M.module_of = function(task)
  for _, pair in ipairs(task.pairs or {}) do
    local key = pair.key.text
    if not M.TASK[key] and not NESTED[key] and not key:match("^with_") then
      return pair
    end
  end
end

M.BARE = set({ "when", "changed_when", "failed_when", "until", "that" })

M.MAGIC = set({
  "hostvars",
  "groups",
  "group_names",
  "inventory_hostname",
  "inventory_hostname_short",
  "inventory_dir",
  "inventory_file",
  "play_hosts",
  "playbook_dir",
  "role_path",
  "role_name",
  "role_names",
  "omit",
  "item",
  "environment",
  "vars",
  "template_host",
  "template_path",
  "template_fullpath",
  "template_destpath",
  "template_uid",
  "template_run_date",
})

M.magic = function(name)
  return M.MAGIC[name] == true
    or name:match("^ansible_") ~= nil
    or name:match("^facter_") ~= nil
    or name:match("^ohai_") ~= nil
end

return M
