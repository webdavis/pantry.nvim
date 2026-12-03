local git_range = require("pantry.sticky-context.read.git_range")

local M = {}

local DAY = 86400

local add_history = function(values, history, now)
  local recent, quarter = 0, 0
  for time, author in history:gmatch("(%d+)%z([^\r\n]*)") do
    local age = now - tonumber(time)
    values.last_change = values.last_change or { age = age, author = author }
    if age <= 30 * DAY then
      recent = recent + 1
    end
    if age <= 90 * DAY then
      quarter = quarter + 1
    end
  end
  if quarter > 0 then
    values.commits = { recent = recent, quarter = quarter }
  end
end

M.new = function(deps)
  return function(request, done)
    local options = { cwd = request.dir, text = true, env = { GIT_NO_LAZY_FETCH = "1" } }
    local file = "./" .. request.name
    local cancel
    local cancelled = false
    local run = function(command, reply)
      cancel = deps.run(command, options, function(result)
        cancel = nil
        if not cancelled then
          reply(result.code == 0 and result.stdout or nil)
        end
      end)
    end
    run({ "git", "--no-pager", "rev-parse", "--verify", "HEAD" }, function(head)
      local revision = head and head:match("^%x+")
      if not revision then
        return done(nil)
      end
      run({ "git", "--no-pager", "cat-file", "blob", revision .. ":" .. file }, function(committed)
        local text = committed and deps.text(request)
        if not text then
          return done(nil)
        end
        local first, last = request.first, request.last
        local values = {}
        if committed ~= text then
          local added, removed
          first, last, added, removed = git_range.of(first, last, deps.diff(committed, text))
          if added + removed > 0 then
            values.uncommitted = { added = added, removed = removed }
          end
        end
        if not first then
          return done(values)
        end
        local range = ("%d,%d:%s"):format(first, last, file)
        run({
          "git",
          "--no-pager",
          "log",
          "-s",
          "--no-ext-diff",
          "--no-textconv",
          "--no-show-signature",
          "--format=%ct%x00%an",
          "-L",
          range,
          revision,
          "--",
        }, function(history)
          if history then
            add_history(values, history, deps.clock())
          end
          done(next(values) and values or nil)
        end)
      end)
    end)
    return function()
      cancelled = true
      if cancel then
        cancel()
      end
    end
  end
end

return M
