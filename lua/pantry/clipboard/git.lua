local location = require("pantry.clipboard.location")

local github_repository = function(remote)
  local authority, path = remote:match("^%a[%w+.-]*://([^/]+)/(.+)$")
  if not authority then
    authority, path = remote:match("^([^/:]+):(.+)$")
  end
  local host = authority and authority:match("[^@]+$")
  if host and host:lower():gsub(":%d+$", "") == "github.com" then
    return path:match("^([%w_.-]+/[%w_.-]+)/?$")
  end
end

local without_head = function(ctx)
  if ctx.git({ "rev-parse", "--git-dir" }) then
    return "the repository has no commit yet"
  end
  return "the file is not in a git repository"
end

local permalink = function(ctx)
  local commit, reason = ctx.git({ "rev-parse", "HEAD" })
  if not commit then
    return nil, reason or without_head(ctx)
  end
  local name = vim.fs.basename(ctx.real_path)
  local entry, file_reason = ctx.git({ "--literal-pathspecs", "ls-tree", "-z", "--full-name", commit, "--", name })
  local file = entry and entry:match("^%d+ blob %x+\t([^%z]+)%z$")
  if not file then
    return nil, file_reason or "the file is not in this commit"
  end
  local remote, remote_reason = ctx.git({ "config", "--get", "remote.origin.url" })
  if not remote then
    return nil, remote_reason or "the repository has no origin remote"
  end
  local repository = github_repository(remote)
  if not repository then
    return nil, "the origin remote is not on GitHub"
  end
  local lines = location.lines(ctx):gsub("-", "-L")
  local link = ("https://github.com/%s/blob/%s/%s#L%s"):format(
    repository:gsub("%.git$", ""),
    commit,
    (vim.fn.has("nvim-0.13") == 1 and vim.uri.encode or vim.uri_encode)(file, "rfc3986"),
    lines
  )
  local warnings = {}
  if ctx.git({ "branch", "-r", "--contains", commit }) == "" then
    table.insert(warnings, "the commit is not pushed yet")
  end
  if ctx.modified then
    table.insert(warnings, "the buffer has unsaved changes")
  end
  return link, nil, nil, #warnings > 0 and table.concat(warnings, ", ") or nil
end

local why_no_blame = function(ctx)
  if ctx.git({ "rev-parse", "--verify", "--quiet", "HEAD" }) then
    return "git has no commit for this line"
  end
  return without_head(ctx)
end

local separators = { unix = "\n", dos = "\r\n", mac = "\r" }

local as_saved = function(lines, fileformat, endofline)
  local separator = separators[fileformat]
  local text = table.concat(lines, separator)
  return endofline and text .. separator or text
end

local commit_of_line = function(ctx)
  local line = ctx.first_line .. "," .. ctx.first_line
  local file = vim.fs.basename(ctx.real_path)
  local source = as_saved(ctx.read_buffer(ctx.buf))
  local blame, reason = ctx.git({ "blame", "-L", line, "--porcelain", "--contents", "-", "--", file }, source)
  local sha = (blame or ""):match("^(%x+)%s")
  if not sha then
    return nil, reason or why_no_blame(ctx)
  elseif sha:match("^0+$") then
    return nil, "the line is not committed yet"
  end
  return sha
end

return {
  github_link = {
    desc = "Copy a GitHub link to the line",
    text = permalink,
  },
  github_lines = {
    desc = "Copy a GitHub link to the selected lines",
    mode = "x",
    text = permalink,
  },
  commit = {
    desc = "Copy the SHA of the commit that last changed the line",
    text = commit_of_line,
  },
}
