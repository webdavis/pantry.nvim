local M = {}

local DAY = 86400

local history_of = function(history, now)
  local values = {}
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
  return next(values) and values or nil
end

M.new = function(deps)
  return function(request, done)
    local options = { cwd = request.dir, text = true, env = { GIT_NO_LAZY_FETCH = "1" } }
    local file = "./" .. request.name
    local cancel
    local run = function(command, reply)
      cancel = deps.run(command, options, function(result)
        cancel = nil
        if result.code ~= 0 then
          done(nil)
        else
          reply(result.stdout)
        end
      end)
    end
    run({ "git", "--no-pager", "rev-parse", "--verify", "HEAD" }, function(head)
      local revision = head:match("^%x+")
      run({ "git", "--no-pager", "cat-file", "blob", revision .. ":" .. file }, function(committed)
        if deps.text(request) ~= committed then
          return done(nil)
        end
        local range = ("%d,%d:%s"):format(request.first, request.last, file)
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
          done(history_of(history, deps.clock()))
        end)
      end)
    end)
    return function()
      if cancel then
        cancel()
      end
    end
  end
end

return M
