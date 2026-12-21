local M = {}

local loaded = function(name, key)
  return function(...)
    return require(name)[key](...)
  end
end

local once = function(build)
  local built
  return function()
    built = built or build()
    return built
  end
end

M.new = function()
  local paragraphs = loaded("pantry.jumps.paragraphs", "move")
  local levels = once(function()
    return require("pantry.jumps.levels").new({
      ranges = loaded("pantry.blocks", "ranges"),
      paragraph = paragraphs,
      jump = loaded("pantry.cursor", "jump_to_row"),
    })
  end)
  local diagnostics = once(function()
    return require("pantry.jumps.diagnostics").new(vim.diagnostic, vim.fn.has("nvim-0.13") == 0)
  end)
  local textobjects = once(function()
    return require("pantry.jumps.textobjects").new(require("pantry.jumps.textobject_plugin").load)
  end)
  local textobject_move = function(kind)
    return function(...)
      local args = { n = select("#", ...), ... }
      local move
      return function(...)
        move = move or textobjects()[kind](unpack(args, 1, args.n))
        return move(...)
      end
    end
  end
  return {
    levels = function(...)
      return levels()(...)
    end,
    conflicts = loaded("pantry.jumps.conflicts", "find"),
    context = loaded("pantry.jumps.context", "find"),
    files = loaded("pantry.jumps.files", "move"),
    paragraphs = paragraphs,
    returns = loaded("pantry.jumps.returns", "find"),
    siblings = loaded("pantry.jumps.siblings", "find"),
    diagnostics = {
      errors = function(...)
        return diagnostics().errors(...)
      end,
      warnings = function(...)
        return diagnostics().warnings(...)
      end,
    },
    textobjects = {
      mover = textobject_move("mover"),
      class_starts_or_changes = textobject_move("class_starts_or_changes"),
    },
  }
end

return M
