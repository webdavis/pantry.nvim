local M = {}

M.wanted = function(cmdtype)
  return cmdtype == "/" or cmdtype == "?"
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

M.detach = function()
  vim.api.nvim_create_augroup(group, {})
end

M.attach = function(opts)
  M.detach()
  if opts.complete == false then
    return
  end
  local saved
  vim.api.nvim_create_autocmd("CmdlineEnter", {
    group = group,
    callback = function(event)
      if M.wanted(event.file) then
        saved = M.save({ wildmode = vim.o.wildmode, pattern = vim.fn.getreg("/"), hlsearch = vim.v.hlsearch })
        set(saved.set)
      end
    end,
  })
  vim.api.nvim_create_autocmd("CmdlineChanged", {
    group = group,
    callback = function(event)
      if M.wanted(event.file) then
        vim.fn.wildtrigger()
      end
    end,
  })
  vim.api.nvim_create_autocmd("CmdlineLeave", {
    group = group,
    callback = function(event)
      if saved and M.wanted(event.file) then
        put_back(M.undo(saved, vim.v.event.abort))
        saved = nil
      end
    end,
  })
end

return M
