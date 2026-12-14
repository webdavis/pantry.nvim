local interval = 500

return function(languages, deps)
  local total = #languages
  local finished, succeeded = false, false

  local missing = function()
    local installed = deps.installed()
    return vim.tbl_filter(function(language)
      return not vim.list_contains(installed, language)
    end, languages)
  end

  local count = function()
    return total - #missing()
  end

  local message
  local shown
  local ended = false
  local cancel_check

  local function report()
    if ended then
      return
    end
    local done = count()
    local percent = math.floor(done * 100 / total)
    if finished then
      ended = true
      if succeeded and done == total then
        message(("%d parsers installed"):format(total), "success", 100)
      else
        local text = ("%d of %d parsers installed"):format(done, total)
        if done < total then
          text = text .. ", missing: " .. table.concat(missing(), ", ")
        end
        message(text, "failed", percent)
      end
    else
      cancel_check = deps.defer(report, interval)
      if done ~= shown then
        shown = done
        message(("installing parsers %d of %d"):format(done, total), "running", percent)
      end
    end
  end

  local job = {}

  job.start = function()
    local incomplete = count() < total
    deps.install(languages, function(err, success)
      finished, succeeded = true, not err and success == true
    end)
    if incomplete and not ended then
      message = deps.progress()
      report()
    end
  end

  job.stop = function()
    if not ended then
      ended = true
      if cancel_check then
        cancel_check()
        message("no longer waiting for parsers", "cancel")
      end
    end
  end

  return job
end
