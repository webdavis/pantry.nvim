local M = {}

local interval = 500
local max_checks = 60

M.new = function(deps)
  local waiting = {}
  local closed = false

  local function check_later(language, checks)
    waiting[language].cancel_check = deps.defer(function()
      if closed then
        return
      end
      local install = waiting[language]
      if deps.is_built(language) then
        waiting[language] = nil
        for buf in pairs(install.bufs) do
          deps.start(buf, language)
        end
        install.message(language .. " installed", "success", 100)
      elseif checks < max_checks then
        check_later(language, checks + 1)
      else
        waiting[language] = nil
        install.message(language .. " did not install", "failed")
      end
    end, interval)
  end

  local queue = {}

  queue.add = function(buf, language)
    if closed then
      return
    end
    if waiting[language] then
      waiting[language].bufs[buf] = true
      return
    end
    local message = deps.progress()
    waiting[language] = { bufs = { [buf] = true }, message = message }
    check_later(language, 1)
    deps.install(language)
    if not closed then
      message("installing " .. language .. "…", "running")
    end
  end

  queue.forget = function(buf)
    for _, install in pairs(waiting) do
      install.bufs[buf] = nil
    end
  end

  queue.close = function()
    closed = true
    for language, install in pairs(waiting) do
      install.cancel_check()
      install.message("no longer waiting for " .. language, "cancel")
    end
    waiting = {}
  end

  return queue
end

return M
