local M = {}

M.new = function(deps)
  local api, decide = deps.api, deps.decide
  local changed = deps.changed
  local catalog = deps.catalog
  local state = deps.state or { ownership = deps.new_ownership(), overrides = {} }
  local ownership, overrides = state.ownership, state.overrides
  for buf, name in pairs(overrides) do
    if not catalog:filetype(name) then
      overrides[buf] = nil
    end
  end
  local live = true

  local function safe_decide(path, buf)
    local ok, decision = pcall(decide, path, buf, overrides[buf])
    if ok then
      return decision
    end
    if not deps.is_yaml(path) then
      return
    end
    local message = type(decision) == "string" and decision or "detection raised a non-string error"
    return {
      type = "yaml",
      filetype = catalog:filetype("yaml"),
      source = "fallback",
      problems = { { source = "detection", message = message } },
    }
  end

  local function loaded_path(buf)
    if api.nvim_buf_is_loaded(buf) then
      local path = api.nvim_buf_get_name(buf)
      if path ~= "" then
        return path
      end
    end
  end

  local function settable_path(buf)
    local path = loaded_path(buf)
    if path and (deps.is_yaml(path) or ownership.owns(buf)) then
      return path
    end
  end

  local function apply(buf, decision)
    ownership.apply(buf, decision)
    changed(buf)
  end

  local function observe_ownership(buf, observe)
    local owned = ownership.owns(buf)
    local result = observe(buf)
    if owned and not ownership.owns(buf) then
      changed(buf)
    end
    return result
  end

  local function get(buf)
    return observe_ownership(buf, ownership.get)
  end

  local function forget(buf)
    overrides[buf] = nil
    observe_ownership(buf, ownership.clear)
  end

  local function give_back(buf)
    api.nvim_set_option_value("filetype", deps.own_filetype(buf) or "", { buf = buf })
  end

  local function release(buf)
    forget(buf)
    give_back(buf)
  end

  local function override(buf, path, name)
    overrides[buf] = name
    local result = safe_decide(path, buf)
    if not result then
      release(buf)
    elseif live and api.nvim_buf_is_loaded(buf) then
      apply(buf, result)
    end
  end

  local function recheck(buf, unnamed)
    if not api.nvim_buf_is_loaded(buf) or not get(buf) then
      return
    end
    local path = loaded_path(buf)
    local result = path and safe_decide(path, buf)
    if not result then
      unnamed(buf)
      return
    end
    if live and api.nvim_buf_is_loaded(buf) and ownership.owns(buf) then
      apply(buf, result)
    end
  end

  return {
    names = catalog.names,
    can_set = function(buf)
      return live and settable_path(buf) ~= nil
    end,
    detect = function(path, buf)
      if buf and buf > 0 then
        local name = loaded_path(buf)
        -- Neovim looks up a backup file again under its name without the suffix.
        if not name or deps.is_yaml(name) ~= deps.is_yaml(path) then
          return
        end
      end
      local decision = safe_decide(path, buf)
      if not decision then
        return
      end
      if not buf or buf <= 0 then
        return decision.filetype
      end
      return decision.filetype,
        function(target)
          if live and loaded_path(target) then
            if pcall(ownership.publish, target, decision, true) then
              changed(target)
            end
          end
        end
    end,
    get = get,
    set = function(buf, name)
      local path = assert(settable_path(buf), "yamlect: expected a loaded YAML buffer or one yamlect named")
      local checked, problem = catalog:find(name)
      if not checked then
        error(problem .. "; valid types: " .. table.concat(catalog:names(), ", "), 0)
      end
      override(buf, path, checked)
    end,
    reset = function(buf)
      local path = assert(settable_path(buf), "yamlect: expected a loaded YAML buffer or one yamlect named")
      override(buf, path, nil)
    end,
    filetype_changed = function(buf)
      observe_ownership(buf, ownership.filetype_changed)
    end,
    option_changed = get,
    forget = forget,
    name_changed = function(buf)
      if not deps.is_yaml(api.nvim_buf_get_name(buf)) then
        recheck(buf, forget)
      end
    end,
    redetect = function(buf)
      recheck(buf, release)
    end,
    disable = function(keep_buffers)
      live = false
      if keep_buffers then
        return state, ownership.named()
      end
      local other_names = {}
      for _, buf in ipairs(ownership.named()) do
        if api.nvim_buf_is_valid(buf) and not deps.is_yaml(api.nvim_buf_get_name(buf)) and ownership.get(buf) then
          other_names[#other_names + 1] = buf
        end
      end
      ownership.clear_all()
      for _, buf in ipairs(other_names) do
        give_back(buf)
      end
    end,
  }
end

return M
