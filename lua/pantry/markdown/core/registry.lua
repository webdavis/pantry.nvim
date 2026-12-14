local M = {}

M.new = function(actions)
  local motion = { "n", "x", "o" }
  return {
    { lhs = "]x", modes = motion, desc = "Next checkbox", action = actions.next_checkbox },
    { lhs = "[x", modes = motion, desc = "Previous checkbox", action = actions.previous_checkbox },
    { lhs = "]`", modes = motion, desc = "Next code block", action = actions.next_fence },
    { lhs = "[`", modes = motion, desc = "Previous code block", action = actions.previous_fence },
    { lhs = "<C-CR>", modes = { "n", "i" }, desc = "Toggle task", action = actions.toggle_task },
  }
end

return M
