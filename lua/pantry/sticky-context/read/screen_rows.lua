local M = {}

-- Gives a function that says how many rows of `win` are above a line, counting folds, wrapped
-- text, virtual lines and concealed lines as the screen shows them. It is negative for a line
-- that starts above the window. For a line below the window it is at least the window's height.
M.new = function(editor)
  return function(win)
    local view = editor.win_call(win, editor.winsaveview)
    local window_height = editor.win_get_height(win)
    local height = function(first, column, last, most)
      return editor.win_text_height(win, {
        start_row = first - 1,
        start_vcol = column,
        end_row = last - 1,
        max_height = most,
      }).all
    end
    return function(line)
      if line < view.topline then
        return -1
      end
      local own = height(line, 0, line)
      return view.topfill + height(view.topline, view.skipcol, line, window_height + own) - own
    end
  end
end

return M
