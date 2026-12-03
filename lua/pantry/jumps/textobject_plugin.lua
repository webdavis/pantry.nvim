local M = {}

local way = { [1] = "goto_next", [-1] = "goto_previous" }

M.load = function()
  local ok, move = pcall(require, "nvim-treesitter-textobjects.move")
  if not ok then
    return
  end
  local shared = require("nvim-treesitter-textobjects.shared")
  local config = require("nvim-treesitter-textobjects.config")
  return {
    remember = function(direction, start, captures, group)
      local suffix = start == nil and "" or (start and "_start" or "_end")
      local repeat_captures = {}
      move[way[direction] .. suffix](repeat_captures, group)
      for index, capture in ipairs(captures) do
        repeat_captures[index] = capture
      end
    end,
    set_jumps = function()
      return config.move.set_jumps
    end,
    ranges = function(buf, captures, group)
      local groups = {}
      for index, capture in ipairs(captures) do
        local ranges = {}
        shared.find_best_range(buf, capture, group, function(range)
          ranges[#ranges + 1] = range
          return false
        end)
        groups[index] = ranges
      end
      return groups
    end,
  }
end

return M
