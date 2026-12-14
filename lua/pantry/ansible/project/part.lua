local doc = require("pantry.ansible.project.present.doc")
local hover = require("pantry.ansible.project.present.hover")
local index = require("pantry.ansible.project.core.index")
local lookup = require("pantry.ansible.project.core.lookup")
local messages = require("pantry.ansible.project.present.messages")
local output = require("pantry.ansible.project.core.output")
local text = require("pantry.ansible.present.text")

local M = {}

M.new = function(deps)
  local part = { options = {}, defaults = {}, actions = {}, api = {} }

  local notify = function(message, level)
    deps.notify(text.clip(message, deps.width()), level or vim.log.levels.WARN)
  end

  local read = function(buf)
    if not deps.yaml() then
      return nil
    end
    local path = vim.api.nvim_buf_get_name(buf)
    return index.build(deps.files.describe(deps.root(path))), path
  end

  local cursor = function()
    local position = vim.api.nvim_win_get_cursor(0)
    return position[1] - 1, position[2]
  end

  local open = function(target)
    local opened, problem = pcall(vim.cmd.edit, vim.fn.fnameescape(target.path))
    if not opened then
      notify(problem, vim.log.levels.ERROR)
      return
    end
    pcall(vim.api.nvim_win_set_cursor, 0, { target.row + 1, target.col })
  end

  local to_quickfix = function(title, targets)
    local items = vim.tbl_map(function(target)
      return { filename = target.path, lnum = target.row + 1, col = target.col + 1, text = messages.target_text(target) }
    end, targets)
    vim.fn.setqflist({}, " ", { title = title, items = items })
    vim.cmd("botright copen")
  end

  local go = function(buf)
    local idx, path = read(buf)
    if not idx then
      return false
    end
    local targets, what = lookup.targets(idx, path, cursor())
    if #targets == 0 then
      return false
    end
    local found = vim.tbl_filter(function(target)
      return target.missing == nil
    end, targets)
    if #found == 0 then
      notify(messages.missing(targets[1]))
    elseif #found == 1 then
      open(found[1])
    else
      to_quickfix(messages.list_title(what), found)
    end
    return true
  end

  local answer = function(request, label, format)
    local cached = deps.ask.cached(request.root, request.key)
    if cached then
      return format(cached)
    end
    local shown = deps.float.show(doc.loading(label))
    deps.ask.run(request, function(result)
      deps.float.replace(shown, result.ok and format(result) or doc.failed(label, result.problem))
    end)
    return {}
  end

  local json = function(stdout)
    local decoded = output.decode(stdout)
    return { ok = decoded ~= nil, value = decoded, problem = "Ansible gave no answer." }
  end

  local docs = function(root, what)
    local args = what.kind == "keyword" and { "-j", "-t", "keyword", what.name } or { "-j", what.name }
    local request = { root = root, key = ("doc %s %s"):format(what.kind, what.name), tool = "ansible-doc", args = args }
    request.cwd = deps.quiet
    request.env = { ANSIBLE_CONFIG = vim.fs.joinpath(deps.quiet, "ansible.cfg") }
    request.parse = json
    return answer(request, what.name, function(result)
      return doc[what.kind](what.name, result.value)
    end)
  end

  local preview = function(path)
    if vim.fn.isdirectory(path) == 1 then
      return { directory = true, lines = {} }
    end
    local ok, lines = pcall(vim.fn.readfile, path, "", 11)
    return { lines = ok and lines or {} }
  end

  local describe = function(idx, what)
    local root = idx.project.root
    if what.kind == "file" then
      return hover.file(root, what.ref, what.ref.found and preview(what.ref.found))
    elseif what.kind == "role" then
      return hover.role(root, what.ref, what.ref.found and lookup.role_info(idx, what.ref.found))
    elseif what.kind == "handler" then
      return hover.handlers(root, what.name, lookup.handlers(idx, what.name), deps.files.lines)
    elseif what.kind == "module" or what.kind == "keyword" then
      return docs(root, what)
    end
  end

  local look = function(buf)
    local idx, path = read(buf)
    local what = idx and lookup.at(idx, path, cursor())
    local lines = what and describe(idx, what)
    if not lines then
      return false
    end
    if #lines > 0 then
      deps.float.show(lines)
    end
    return true
  end

  part.lookups = { K = look, gf = go }

  part.validate = function() end

  local group

  part.setup = function()
    group = vim.api.nvim_create_augroup("pantry.ansible.project", {})
    vim.api.nvim_create_autocmd("VimLeavePre", { group = group, callback = deps.ask.stop })
  end

  part.disable = function()
    if group then
      vim.api.nvim_del_augroup_by_id(group)
      group = nil
    end
    deps.ask.stop()
    deps.files.forget()
  end

  part.health = function() end

  return part
end

return M
