local find = require("pantry.markdown.find")
local cursor = require("pantry.cursor")
local toggle = require("pantry.markdown.toggle")

local jump = function(find, direction)
  return function()
    cursor.jump(find, direction, vim.v.count1)
  end
end

local motion = { "n", "x", "o" }

return {
  { lhs = "]x", modes = motion, desc = "Next checkbox", action = jump(find.checkboxes, 1) },
  { lhs = "[x", modes = motion, desc = "Previous checkbox", action = jump(find.checkboxes, -1) },
  { lhs = "]`", modes = motion, desc = "Next code block", action = jump(find.fences, 1) },
  { lhs = "[`", modes = motion, desc = "Previous code block", action = jump(find.fences, -1) },
  { lhs = "<C-CR>", modes = { "n", "i" }, desc = "Toggle task", action = toggle },
}
