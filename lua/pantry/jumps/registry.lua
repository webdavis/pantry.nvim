local M = {}

local textobject = function(next, prev, what, move)
  return {
    keys = { next = next, prev = prev },
    desc = { next = "Next " .. what, prev = "Previous " .. what },
    modes = { "n", "x", "o" },
    move = move,
  }
end

local class = { "@class.outer", "@class.inner" }
local func = { "@function.outer", "@function.inner" }
local loop = { "@loop.outer", "@loop.inner" }
local conditional = { "@conditional.outer", "@conditional.inner" }

M.new = function(deps)
  local mover = deps.textobjects.mover
  return {
    {
      keys = { next = "}", prev = "{" },
      desc = { next = "One block level in", prev = "One block level out" },
      modes = { "n" },
      move = deps.levels,
    },
    {
      keys = { next = "]j", prev = "[j" },
      desc = { next = "Next node at this level", prev = "Previous node at this level" },
      modes = { "n", "x", "o" },
      find = deps.siblings,
    },
    {
      keys = { next = "]r", prev = "[r" },
      desc = { next = "Next return", prev = "Previous return" },
      modes = { "n", "x", "o" },
      find = deps.returns,
    },
    {
      keys = { next = "]n", prev = "[n" },
      desc = { next = "Next conflict marker", prev = "Previous conflict marker" },
      modes = { "n" },
      find = deps.conflicts,
    },
    {
      keys = { next = "]P", prev = "[P" },
      desc = { next = "Next paragraph", prev = "Previous paragraph" },
      modes = { "n", "x", "o" },
      move = deps.paragraphs,
    },
    {
      keys = { next = "]E", prev = "[E" },
      desc = { next = "Next error", prev = "Previous error" },
      modes = { "n" },
      move = deps.diagnostics.errors,
    },
    {
      keys = { next = "]W", prev = "[W" },
      desc = { next = "Next warning", prev = "Previous warning" },
      modes = { "n" },
      move = deps.diagnostics.warnings,
    },
    {
      keys = { next = "]f", prev = "[f" },
      desc = { next = "Next file in folder", prev = "Previous file in folder" },
      modes = { "n" },
      move = deps.files,
    },
    {
      keys = { next = "]]", prev = "[[" },
      desc = { next = "Last line of the block", prev = "First line of the block" },
      modes = { "n" },
      find = deps.context,
    },
    textobject("]c", "[c", "class start or diff change", deps.textobjects.class_starts_or_changes(class)),
    textobject("]C", "[C", "class end", mover(false, class)),
    textobject("]m", "[m", "function start", mover(true, func)),
    textobject("]M", "[M", "function end", mover(false, func)),
    textobject("]l", "[l", "loop start", mover(true, loop)),
    textobject("]L", "[L", "loop end", mover(false, loop)),
    textobject("]s", "[s", "local scope", mover(nil, "@local.scope", "locals")),
    textobject("]z", "[z", "fold", mover(nil, "@fold", "folds")),
    textobject("]k", "[k", "conditional", mover(nil, conditional)),
    textobject("]v", "[v", "assignment", mover(true, "@assignment.outer")),
    textobject("],", "[,", "argument", mover(true, "@parameter.inner")),
    textobject("]3", "[3", "comment", mover(true, "@comment.outer")),
  }
end

return M
