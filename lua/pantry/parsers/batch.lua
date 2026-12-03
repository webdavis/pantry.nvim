local interval = 500

return function(languages, deps)
  local total = #languages
  local finished, succeeded = false, false
  local stopped = false
  local stop = function()
    stopped = true
  end

  local count = function()
    local installed = deps.installed()
    return #vim.tbl_filter(function(language)
      return vim.list_contains(installed, language)
    end, languages)
  end

  local missing = count() < total
  deps.install(languages, function(err, success)
    finished, succeeded = true, not err and success == true
  end)
  if not missing then
    return stop
  end
  local message = deps.progress()
  local shown

  local function report()
    if stopped then
      return
    end
    local done = count()
    local percent = math.floor(done * 100 / total)
    if finished and succeeded and done == total then
      message(("%d parsers installed"):format(total), "success", 100)
    elseif finished then
      message(("%d of %d parsers installed"):format(done, total), "failed", percent)
    else
      if done ~= shown then
        shown = done
        message(("installing parsers %d of %d"):format(done, total), "running", percent)
      end
      deps.defer(report, interval)
    end
  end

  report()
  return stop
end
