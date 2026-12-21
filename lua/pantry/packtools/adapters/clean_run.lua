return {
  nvim = vim.v.progpath,
  install_command = function(src)
    return ("lua vim.pack.add({ %q }, { confirm = false })"):format(src)
  end,
  temp_dir = function()
    return assert(vim.uv.fs_mkdtemp(vim.uv.os_tmpdir() .. "/packtools-try-XXXXXX"))
  end,
  has_screen = function()
    return #vim.api.nvim_list_uis() > 0
  end,
  open_terminal = function(run, closed)
    vim.cmd("botright split | enew")
    vim.fn.jobstart(run.argv, { term = true, env = run.env, on_exit = closed })
  end,
  remove_dir = function(path)
    vim.fn.delete(path, "rf")
  end,
}
