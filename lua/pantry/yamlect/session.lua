local M = {}

M.new = function(deps)
  local api, b, bo, decide = deps.api, deps.b, deps.bo, deps.decide
  local applied, expecting_filetype, filetype_owner = {}, {}, {}
  local live = true

  local function publish(buf, decision, will_set_filetype)
    b[buf].yamlect_type = decision.type
    applied[buf] = decision
    expecting_filetype[buf] = will_set_filetype or nil
  end

  local function clear(buf)
    applied[buf], expecting_filetype[buf], filetype_owner[buf] = nil, nil, nil
    b[buf].yamlect_type = nil
  end

  local function filetype_info(buf)
    return api.nvim_get_option_info2("filetype", { buf = buf })
  end

  local function discard_changed(buf)
    local previous = applied[buf]
    if not previous then
      return
    end
    if bo[buf].filetype ~= previous.filetype then
      clear(buf)
      return
    end
    local owner = filetype_owner[buf]
    if owner then
      local now = filetype_info(buf)
      if
        now.last_set_sid ~= owner.last_set_sid
        or now.last_set_linenr ~= owner.last_set_linenr
        or now.last_set_chan ~= owner.last_set_chan
      then
        clear(buf)
      end
    end
  end

  local function safe_decide(path, buf)
    local ok, decision = pcall(decide, path, buf)
    if ok then
      return decision
    end
    local message = type(decision) == "string" and decision or "detection raised a non-string error"
    return {
      type = "yaml",
      filetype = "yaml",
      source = "fallback",
      problems = { { source = "detection", message = message } },
    }
  end

  local function apply(buf, decision)
    local changed = bo[buf].filetype ~= decision.filetype
    publish(buf, decision, changed)
    if changed then
      bo[buf].filetype = decision.filetype
    elseif not filetype_owner[buf] then
      filetype_owner[buf] = filetype_info(buf)
    end
  end

  return {
    detect = function(path, buf)
      local decision = safe_decide(path, buf)
      if not buf or buf <= 0 then
        return decision.filetype
      end
      return decision.filetype,
        function(target)
          if live and api.nvim_buf_is_valid(target) then
            pcall(publish, target, decision, true)
          end
        end
    end,
    get = function(buf)
      discard_changed(buf)
      return applied[buf]
    end,
    filetype_changed = function(buf)
      local ours = expecting_filetype[buf]
      expecting_filetype[buf] = nil
      if not applied[buf] then
        return
      end
      if ours and bo[buf].filetype == applied[buf].filetype then
        filetype_owner[buf] = filetype_info(buf)
      else
        clear(buf)
      end
    end,
    option_changed = discard_changed,
    forget = function(buf)
      if applied[buf] then
        clear(buf)
      end
    end,
    redetect = function(buf)
      if not applied[buf] or not api.nvim_buf_is_loaded(buf) then
        return
      end
      discard_changed(buf)
      if not applied[buf] then
        return
      end
      local path = api.nvim_buf_get_name(buf)
      if not deps.is_yaml(path) then
        clear(buf)
        return
      end
      local result = safe_decide(path, buf)
      if live and api.nvim_buf_is_loaded(buf) and applied[buf] then
        apply(buf, result)
      end
    end,
    disable = function()
      live = false
      for buf in pairs(applied) do
        if api.nvim_buf_is_valid(buf) then
          clear(buf)
        end
      end
    end,
  }
end

return M
