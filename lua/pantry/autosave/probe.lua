local M = {}

local operations = {
  { "rebase-merge", "rebase" },
  { "rebase-apply", "rebase" },
  { "MERGE_HEAD", "merge" },
  { "CHERRY_PICK_HEAD", "cherry-pick" },
  { "REVERT_HEAD", "revert" },
  { "BISECT_LOG", "bisect" },
}

-- A linked worktree has a .git file that names its real git folder.
local git_folder = function(path)
  local dotgit = vim.fs.find(".git", { path = vim.fs.dirname(path), upward = true })[1]
  if not dotgit or vim.fn.isdirectory(dotgit) == 1 then
    return dotgit
  end
  local named = (vim.fn.readfile(dotgit, "", 1)[1] or ""):match("^gitdir: (.+)$")
  if named and not vim.startswith(named, "/") then
    named = vim.fs.joinpath(vim.fs.dirname(dotgit), named)
  end
  return named
end

M.git_operation = function(path)
  local folder = git_folder(path)
  if not folder then
    return
  end
  for _, operation in ipairs(operations) do
    if vim.uv.fs_stat(vim.fs.joinpath(folder, operation[1])) then
      return operation[2]
    end
  end
end

M.has_conflict_markers = function(buf)
  return vim.api.nvim_buf_call(buf, function()
    return vim.fn.search("^<<<<<<< ", "nw") > 0
  end)
end

M.path = vim.api.nvim_buf_get_name

return M
