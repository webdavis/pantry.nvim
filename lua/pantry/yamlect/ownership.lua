local M = {}

M.new = function(api, b, bo)
  local applied, expecting_filetype, filetype_owner = {}, {}, {}

  local function publish(buf, decision, will_set_filetype)
    b[buf].yamlect_type = decision.type
    applied[buf] = decision
    expecting_filetype[buf] = will_set_filetype or nil
  end

  local function clear(buf)
    if applied[buf] then
      applied[buf], expecting_filetype[buf], filetype_owner[buf] = nil, nil, nil
      b[buf].yamlect_type = nil
    end
  end

  local function filetype_info(buf)
    return api.nvim_get_option_info2("filetype", { buf = buf })
  end

  local function differs(buf, owner)
    local now = filetype_info(buf)
    return now.last_set_sid ~= owner.last_set_sid
      or now.last_set_linenr ~= owner.last_set_linenr
      or now.last_set_chan ~= owner.last_set_chan
  end

  local function get(buf)
    local previous = applied[buf]
    local owner = filetype_owner[buf]
    if previous and (bo[buf].filetype ~= previous.filetype or (owner and differs(buf, owner))) then
      clear(buf)
      return nil
    end
    return previous
  end

  return {
    get = get,
    publish = publish,
    owns = function(buf)
      return applied[buf] ~= nil
    end,
    clear = clear,
    named = function()
      return vim.tbl_keys(applied)
    end,
    apply = function(buf, decision)
      local changed = bo[buf].filetype ~= decision.filetype
      publish(buf, decision, changed)
      if changed then
        bo[buf].filetype = decision.filetype
      elseif not filetype_owner[buf] then
        filetype_owner[buf] = filetype_info(buf)
      end
    end,
    filetype_changed = function(buf)
      local expected = expecting_filetype[buf]
      expecting_filetype[buf] = nil
      if expected and applied[buf] and bo[buf].filetype == applied[buf].filetype then
        filetype_owner[buf] = filetype_info(buf)
      else
        clear(buf)
      end
    end,
    clear_all = function()
      for buf in pairs(applied) do
        if api.nvim_buf_is_valid(buf) then
          clear(buf)
        end
      end
    end,
  }
end

return M
