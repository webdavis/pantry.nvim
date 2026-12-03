local M = {}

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
          local time, author = history:match("(%d+)%z([^\r\n]*)")
          done(time and { last_change = { age = deps.clock() - tonumber(time), author = author } } or nil)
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
