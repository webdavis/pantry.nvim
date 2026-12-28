local M = {}

-- Gives a function that says how many rows of `win` are above a line, counting folds, wrapped
-- text, virtual lines and concealed lines as the screen shows them. It is negative for a line
-- that starts above the window.
M.new = function(editor)
  return function(win)
    local view = editor.win_call(win, editor.winsaveview)
    local height = function(first, column, last)
      return editor.win_text_height(win, { start_row = first - 1, start_vcol = column, end_row = last - 1 }).all
    end
    return function(line)
      if line < view.topline then
        return -1
      end
      return view.topfill + height(view.topline, view.skipcol, line) - height(line, 0, line)
    end
  end
end

return M
