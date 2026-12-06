local M = {}

M.new = function(api, session)
  local group = api.nvim_create_augroup("pantry.yamlect", {})
  api.nvim_create_autocmd("BufWritePost", {
    group = group,
    nested = true,
    callback = function(event)
      session.redetect(event.buf)
    end,
  })
  api.nvim_create_autocmd("FileType", {
    group = group,
    callback = function(event)
      session.filetype_changed(event.buf)
    end,
  })
  api.nvim_create_autocmd("OptionSet", {
    group = group,
    pattern = "filetype",
    callback = function(event)
      session.option_changed(event.buf)
    end,
  })
  api.nvim_create_autocmd("BufWinEnter", {
    group = group,
    callback = function(event)
      session.option_changed(event.buf)
    end,
  })
  api.nvim_create_autocmd("BufWipeout", {
    group = group,
    callback = function(event)
      session.forget(event.buf)
    end,
  })
  return function()
    api.nvim_del_augroup_by_id(group)
  end
end

return M
