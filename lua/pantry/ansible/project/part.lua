local hover = require("pantry.ansible.project.present.hover")
local index = require("pantry.ansible.project.core.index")
local lookup = require("pantry.ansible.project.core.lookup")
local messages = require("pantry.ansible.project.present.messages")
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

  local float = function(lines)
    vim.lsp.util.open_floating_preview(lines, "markdown", {
      focus_id = "pantry.ansible.hover",
      max_width = math.max(20, math.min(80, vim.o.columns - 4)),
    })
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
    end
  end

  local look = function(buf)
    local idx, path = read(buf)
    local what = idx and lookup.at(idx, path, cursor())
    local lines = what and describe(idx, what)
    if not lines then
      return false
    end
    float(lines)
    return true
  end

  part.lookups = { K = look, gf = go }

  part.validate = function() end

  part.setup = function() end

  part.disable = function()
    deps.files.forget()
  end

  part.health = function() end

  return part
end

return M
