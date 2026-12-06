local M = {}

local step_limit = 1000000
local step_problem = "step limit exceeded"
local sethook = debug.sethook

local function clear_hook(...)
  sethook()
  return ...
end

local function result(ok, ...)
  if ok then
    return true, ...
  end
  local problem = ...
  return false, type(problem) == "string" and problem or "Lua code raised a non-string error"
end

local function thread_result(thread, ...)
  if coroutine.status(thread) == "suspended" then
    return false, "guarded Lua may not yield"
  end
  return ...
end

M.run = function(fn, ...)
  if jit and debug.getinfo(fn, "S").what ~= "C" then
    jit.off(fn, true)
  end
  local caller, main = coroutine.running()
  local thread
  if caller and not main then
    thread = coroutine.create(function(...)
      return fn(...)
    end)
  end
  local hook, mask, count = debug.gethook()
  local tripped = false

  local invoke
  local function stop()
    local running = debug.getinfo(2, "f").func
    if running == invoke or running == clear_hook then
      return
    end
    tripped = true
    sethook(stop, "", 1)
    error(step_problem, 0)
  end

  invoke = function(...)
    sethook(stop, "", step_limit)
    if thread then
      return thread_result(thread, clear_hook(coroutine.resume(thread, ...)))
    end
    return clear_hook(pcall(fn, ...))
  end

  local function restore_hook(protected, ...)
    sethook(hook, mask, count)
    if tripped then
      return false, step_problem
    end
    if not protected then
      return result(false, ...)
    end
    return result(...)
  end

  return restore_hook(pcall(invoke, ...))
end

return M
