local M = {}

M.text = function(view)
  return view and (view.notice or ("%d/%d"):format(view.place.current, #view.matches)) or ""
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
