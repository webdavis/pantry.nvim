local M = {}

M.new = function(captures, parse_query, start_rows)
  local reader = function(source)
    local query_for = function(lang)
      return parse_query(lang, source)
    end
    return function(buf)
      return start_rows(captures(buf, query_for, "jump"))
    end
  end

  return {
    fences = reader("(fenced_code_block) @jump"),
    checkboxes = reader("[(task_list_marker_checked) (task_list_marker_unchecked)] @jump"),
  }
end

return M
