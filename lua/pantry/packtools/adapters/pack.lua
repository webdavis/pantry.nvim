local M = {}

local problem_of = function(block)
  local name, message = block:match("^`([^`\n]+)`:\n(.*)$")
  local version = message:match("^[^\n]*`([^`\n]+)` is not a branch/tag/commit")
  if version then
    return { plugin = name, field = "version", message = version .. " is not a branch, tag or commit" }
  end
  return { plugin = name, field = "install", message = message }
end

local problems_of = function(raised)
  local failure = raised:gsub("^[^\n]-:%d+: ", "", 1)
  local blocks = failure:match("^vim%.pack:\n\n(`.*)$")
  if not blocks then
    return { { plugin = "vim.pack", field = "install", message = failure } }
  end
  local problems = {}
  for block in vim.gsplit(blocks:gsub("\n\n(`[^`\n]+`:\n)", "\0%1"), "\0", { plain = true }) do
    problems[#problems + 1] = problem_of(block)
  end
  return problems
end

M.new = function(pack, notice)
  local adapter = {}

  adapter.add = function(entries)
    local specs = {}
    for _, entry in ipairs(entries) do
      if entry.src then
        specs[#specs + 1] = { name = entry.name, src = entry.src, version = entry.version }
      end
    end
    if #specs == 0 then
      return
    end
    local ok, failure = pcall(pack.add, specs, { load = function() end, confirm = false })
    if ok then
      return
    end
    for _, problem in ipairs(problems_of(tostring(failure))) do
      notice(problem)
    end
  end

  return adapter
end

return M
