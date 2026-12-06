local M = {}

local message = "yamlect: Found untrusted project rules. To enable them, choose (v)iew then run `:Yamlect trust`:\n"

M.should_ask = function(facts)
  return facts.state == "untrusted"
    and not facts.asked
    and facts.real_file == true
    and facts.mode == "n"
    and facts.ui_attached == true
    and not facts.recording
end

M.new = function(deps)
  local api, bo, fn, asked = deps.api, deps.bo, deps.fn, deps.asked
  return function(buf)
    local applied = deps.applied(buf)
    local previous = applied and applied.project
    if not previous or previous.state ~= "untrusted" or asked[applied.root] then
      return
    end

    local path = api.nvim_buf_get_name(buf)
    local ui_attached = #api.nvim_list_uis() > 0
    local stat = ui_attached and bo[buf].buftype == "" and deps.stat(path)
    local facts = {
      state = previous.state,
      real_file = type(stat) == "table" and stat.type == "file",
      mode = fn.mode(),
      ui_attached = ui_attached,
      recording = fn.reg_recording() ~= "",
      asked = asked[applied.root],
    }
    if not M.should_ask(facts) then
      return
    end

    local project = deps.project_at(buf)
    if not project then
      return
    end
    local root = deps.canonical(project.root) or project.root
    facts.asked = asked[root]
    facts.state = not facts.asked and deps.status(project) or nil
    if not M.should_ask(facts) then
      return
    end
    asked[root], asked[project.root] = true, true
    local choice = fn.confirm(message .. fn.strtrans(project.path), "&ignore\n&view\n&deny", 1)
    if choice == 2 then
      deps.view(project.root)
    elseif choice == 3 then
      deps.deny(project)
    end
  end
end

return M
