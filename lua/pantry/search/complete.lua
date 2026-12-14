local M = {}

M.wanted = function(cmdtype, lines)
  return (cmdtype == "/" or cmdtype == "?") and lines <= 5000
end

M.swap = function(options)
  if vim.startswith(options.wildmode, "noselect") then
    return { set = {}, restore = {} }
  end
  return { set = { wildmode = "noselect,full" }, restore = { wildmode = options.wildmode } }
end

M.save = function(state)
  local swap = M.swap(state)
  return { set = swap.set, restore = swap.restore, pattern = state.pattern, hlsearch = state.hlsearch }
end

M.undo = function(saved, aborted)
  if aborted then
    return { options = saved.restore, pattern = saved.pattern, hlsearch = saved.hlsearch }
  end
  return { options = saved.restore }
end

local set = function(options)
  for name, value in pairs(options) do
    vim.cmd(("noautocmd let &%s = %s"):format(name, vim.fn.string(value)))
  end
end

local put_back = function(undo)
  set(undo.options)
  if undo.pattern then
    -- Neovim puts back its own search state when an autocommand ends, so this has to wait until after it.
    vim.schedule(function()
      vim.fn.setreg("/", undo.pattern)
      vim.v.hlsearch = undo.hlsearch
    end)
  end
end

local group = "pantry.search.complete"

M.new = function()
  local saved
  local completion = {}

  local restore = function(aborted)
    if saved then
      local undo = M.undo(saved, aborted)
      if vim.o.wildmode ~= saved.set.wildmode then
        undo.options = {}
      end
      saved = nil
      put_back(undo)
    end
  end

  completion.detach = function()
    pcall(vim.api.nvim_del_augroup_by_name, group)
    restore(false)
  end

  completion.attach = function(opts)
    completion.detach()
    if opts.complete == false then
      return
    end
    vim.api.nvim_create_augroup(group, {})
    vim.api.nvim_create_autocmd("CmdlineEnter", {
      group = group,
      callback = function(event)
        if M.wanted(event.file, vim.api.nvim_buf_line_count(0)) then
          saved = M.save({ wildmode = vim.o.wildmode, pattern = vim.fn.getreg("/"), hlsearch = vim.v.hlsearch })
          set(saved.set)
        end
      end,
    })
    vim.api.nvim_create_autocmd("CmdlineChanged", {
      group = group,
      callback = function(event)
        if saved and M.wanted(event.file, vim.api.nvim_buf_line_count(0)) then
          vim.fn.wildtrigger()
        end
      end,
    })
    vim.api.nvim_create_autocmd("CmdlineLeave", {
      group = group,
      callback = function(event)
        if event.file == "/" or event.file == "?" then
          restore(vim.v.event.abort)
        end
      end,
    })
  end

  return completion
end

return M
