local M = {}

M.text = function(view)
  if not view then
    return ""
  end
  if view.notice then
    return view.notice
  end
  local total = (view.partial and ">" or "") .. #view.matches
  local count = (view.beyond and total or view.place.current) .. "/" .. total
  return view.scope and count .. " " .. view.scope or count
end

M.new = function(notify)
  local published = ""
  return function(text)
    if text ~= published then
      published = text
      notify()
    end
  end
end

return M
