local M = {}

M.new = function(replies)
  local pending
  return {
    run = function(command, options, done)
      local git_command = command[3]
      pending = function()
        local reply = replies[git_command]
        done(reply and reply(command, options) or { code = 1 })
      end
      return function()
        pending = nil
      end
    end,
    finish = function()
      while pending do
        local complete = pending
        pending = nil
        complete()
      end
    end,
  }
end

return M
