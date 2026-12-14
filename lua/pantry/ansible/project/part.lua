local index = require("pantry.ansible.project.core.index")
local lookup = require("pantry.ansible.project.core.lookup")
local messages = require("pantry.ansible.project.present.messages")
local text = require("pantry.ansible.present.text")

local M = {}

M.new = function(deps)
  local part = { options = {}, defaults = {}, actions = {}, api = {} }
  local attached = {}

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

  local go = function(buf, fallback)
    local idx, path = read(buf)
    if not idx then
      return fallback()
    end
    local targets, what = lookup.targets(idx, path, cursor())
    if #targets == 0 then
      return fallback()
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
  end

  local fallback = function(previous, lhs)
    return function()
      if previous.callback then
        previous.callback()
      elseif previous.rhs then
        vim.api.nvim_feedkeys(vim.keycode(previous.rhs), previous.noremap == 1 and "n" or "m", false)
      else
        local ran, problem = pcall(vim.cmd.normal, { vim.v.count1 .. lhs, bang = true })
        if not ran then
          notify(problem:gsub("^Vim:", ""), vim.log.levels.ERROR)
        end
      end
    end
  end

  part.attach = function(buf)
    local keymaps = deps.keys.new()
    local previous = vim.api.nvim_buf_call(buf, function()
      return vim.fn.maparg("gf", "n", false, true)
    end)
    keymaps.map("n", "gf", function()
      go(buf, fallback(previous, "gf"))
    end, { buffer = buf, desc = "ansible: Go to the file, role, handler or variable on this line" })
    attached[buf] = keymaps
  end

  part.detach = function(buf)
    if attached[buf] then
      attached[buf].unmap()
      attached[buf] = nil
    end
  end

  part.validate = function() end

  part.setup = function() end

  part.disable = function()
    for buf in pairs(attached) do
      part.detach(buf)
    end
    deps.files.forget()
  end

  part.health = function() end

  return part
end

return M
