local M = {}

M.new = function(api, session, decide_again)
  local group = api.nvim_create_augroup("pantry.yamlect", { clear = false })
  local ids = {}
  local function on(events, handle, options)
    options = options or {}
    options.group = group
    options.callback = function(event)
      handle(event.buf)
    end
    ids[#ids + 1] = api.nvim_create_autocmd(events, options)
  end

  on("BufWritePost", function(buf)
    decide_again(buf)
    session.project_editor.saved(buf)
  end, { nested = true })
  on("SafeState", session.project_editor.prompt, { nested = true })
  on("FileType", session.filetype_changed)
  on("OptionSet", session.option_changed, { pattern = "filetype" })
  on("BufWinEnter", session.option_changed)
  on("BufFilePost", session.name_changed)
  on("BufWipeout", session.forget)
  return function()
    for _, id in ipairs(ids) do
      pcall(api.nvim_del_autocmd, id)
    end
  end
end

return M
