local M = {}

M.make_tools = function(overrides)
  local fake = {
    opened = {},
    root = function()
      return "/work/pantry"
    end,
    recent = function()
      return {}
    end,
    read = function() end,
    exists = function()
      return true
    end,
    realpath = function(path)
      return path
    end,
    wait = function(_, is_ready)
      return is_ready()
    end,
    notify = function() end,
    mode = function()
      return "n"
    end,
  }
  fake.asked = {}
  fake.git = function(_, question, done)
    fake.asked[question[1] .. (question[2] == "--cached" and " --cached" or "")] = done
    if question[1] == "status" and fake.status then
      done(fake.status)
    end
  end
  fake.answer = function(status)
    fake.asked.status(status)
  end
  fake.open = function(path, line)
    table.insert(fake.opened, { path, line })
  end
  for name, tool in pairs(overrides or {}) do
    fake[name] = tool
  end
  return fake
end

M.porcelain = function(head, ...)
  local entries = { "# branch.oid 0123456789abcdef", "# branch.head " .. head }
  for _, file in ipairs({ ... }) do
    local status, path = file:match("^(%S%S) (.*)$")
    local entry = status == "??" and ("? " .. path) or ("1 " .. status .. " N... 100644 100644 100644 0 0 " .. path)
    table.insert(entries, entry)
  end
  return table.concat(entries, "\0") .. "\0"
end

local git = function(root, ...)
  local identity = { "-c", "user.name=Test", "-c", "user.email=test@example.invalid", "-c", "commit.gpgsign=false" }
  local command = vim.list_extend(vim.list_extend({ "git", "-C", root }, identity), { ... })
  local result = vim.system(command):wait()
  assert(result.code == 0, table.concat(command, " ") .. " failed: " .. tostring(result.stderr))
end

M.repository = function(branch, files)
  local root = vim.fn.tempname()
  vim.fn.mkdir(root, "p")
  root = vim.uv.fs_realpath(root)
  git(root, "init", "--quiet", "--initial-branch=" .. branch)
  for name, lines in pairs(files) do
    vim.fn.writefile(lines, root .. "/" .. name)
  end
  git(root, "add", ".")
  git(root, "commit", "--quiet", "-m", "first")
  return root
end

return M
