local git = require("pantry.foyer.git")

local is_file = function(path)
  return vim.fn.filereadable(path) == 1
end

local run = function(argv, options, done)
  local started, job = pcall(vim.system, argv, options, vim.schedule_wrap(done))
  if not started then
    done({ error = (tostring(job):gsub("^[^:]+:%d+: ", "")) })
    return
  end
  return function()
    if not job:is_closing() then
      job:kill("sigkill")
    end
  end
end

return {
  root = function()
    return vim.fs.root(vim.fn.getcwd(), ".git") or vim.fn.getcwd()
  end,
  display_path = function(path)
    return vim.fn.fnamemodify(path, ":~")
  end,
  git = function(root, question, done)
    return run(git.argv(root, question), {}, function(result)
      done(result.code == 0 and result.stdout or nil)
    end)
  end,
  ignored = function(root, paths, done)
    local input = table.concat(paths, "\0") .. "\0"
    return run(git.argv(root, git.ignore), { stdin = input, text = true }, function(result)
      done(git.ignored(result))
    end)
  end,
  run = function(argv, cwd, done)
    return run(argv, { cwd = cwd, text = true }, done)
  end,
  recent = function()
    return vim.v.oldfiles
  end,
  read = function(path)
    return is_file(path) and vim.fn.readfile(path) or nil
  end,
  exists = is_file,
  realpath = function(path)
    return vim.uv.fs_realpath(path) or path
  end,
  mtime = function(path)
    local stat = vim.uv.fs_stat(path)
    return stat and stat.mtime.sec
  end,
  now = os.time,
  open = function(path, line)
    vim.cmd.edit(vim.fn.fnameescape(path))
    if line then
      vim.api.nvim_win_set_cursor(0, { line, 0 })
    end
  end,
}
