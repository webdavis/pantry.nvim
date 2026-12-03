local M = {}

local interval = 500
local max_checks = 60

M.new = function(deps)
  local waiting = {}
  local closed = false

  local function check_later(language, message, checks)
    deps.defer(function()
      if closed then
        return
      end
      if deps.is_built(language) then
        for buf in pairs(waiting[language]) do
          deps.start(buf, language)
        end
        waiting[language] = nil
        message(language .. " installed", "success", 100)
      elseif checks < max_checks then
        check_later(language, message, checks + 1)
      else
        waiting[language] = nil
        message(language .. " did not install", "failed")
      end
    end, interval)
  end

  local queue = {}

  queue.add = function(buf, language)
    if waiting[language] then
      waiting[language][buf] = true
      return
    end
    waiting[language] = { [buf] = true }
    deps.install(language)
    local message = deps.progress()
    message("installing " .. language .. "…", "running")
    check_later(language, message, 1)
  end

  queue.forget = function(buf)
    for _, bufs in pairs(waiting) do
      bufs[buf] = nil
    end
  end

  queue.close = function()
    closed = true
    waiting = {}
  end

  return queue
end

return M
