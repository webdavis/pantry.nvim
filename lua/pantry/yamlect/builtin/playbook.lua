local flow_mapping = require("pantry.yamlect.builtin.line_value").flow("{", "}")

local play_keys = { hosts = true, import_playbook = true, ["ansible.builtin.import_playbook"] = true }

local first_item_index = function(lines)
  for row, line in ipairs(lines) do
    if line:find("^%s*[^%s#]") and not line:find("^%-%-%-%f[%s%z]") then
      return line:find("^%- ") and row or nil
    end
  end
end

local mapping_key = function(line, column)
  local bare = line:match("^([%w_.]+)%s*:%f[%s%z]", column)
  if bare then
    return bare
  end
  local _, quoted = line:match([[^(['"])([%w_.]+)%1%s*:]], column)
  return quoted
end

local flow_kind = function(entries)
  local has_play_key, has_rules
  for _, entry in ipairs(entries) do
    local key = mapping_key(entry, entry:find("%S") or 1)
    has_play_key = has_play_key or play_keys[key]
    has_rules = has_rules or key == "rules"
  end
  if has_play_key then
    return has_rules and "ansible.rulebook" or "ansible.playbook"
  end
end

return function(lines)
  local first = first_item_index(lines)
  if not first then
    return nil
  end

  local first_line = lines[first]
  local first_column = first_line:find("%S", 3)
  if first_column then
    local after_anchor = first_line:match("^&%S+%s*()", first_column)
    if after_anchor then
      first_column = first_line:find("%S", after_anchor)
    end
  end
  local entries = first_column and flow_mapping:match(first_line, first_column)
  if entries then
    return flow_kind(entries)
  end

  local item_column, has_play_key, has_rules
  for row = first, #lines do
    local line = lines[row]
    local column = first_column
    if row ~= first then
      column = line:find("%S")
    end
    if column and not line:find("^#", column) then
      if column == 1 or (item_column and column < item_column) then
        break
      end
      item_column = item_column or column
      if column == item_column then
        local key = mapping_key(line, column)
        if not key and row == first then
          return nil
        end
        has_play_key = has_play_key or play_keys[key]
        has_rules = has_rules or key == "rules"
        if has_play_key and has_rules then
          return "ansible.rulebook"
        end
      end
    end
  end
  if has_play_key then
    return "ansible.playbook"
  end
end
