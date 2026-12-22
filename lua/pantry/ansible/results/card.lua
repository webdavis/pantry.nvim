local diffs = require("pantry.ansible.results.core.diff")
local present = require("pantry.ansible.results.present.card")
local results = require("pantry.ansible.results.core.results")

local M = {}

local HEAD = 2

M.new = function(deps)
  local cards = {}

  cards.open = function(run, entry, selected)
    local first = entry.results[1]
    local source = results.relative(run.root, entry.path)
    local card = {
      title = ("#%d %s"):format(run.id, run.name),
      task = first.task,
      source = ("%s:%d"):format(source, entry.line),
      results = entry.results,
      runs = entry.runs,
      check = run.mode == "check",
      selected = selected or results.first(entry.results),
    }
    local float = deps.float.open("card")
    local list

    local diff = function()
      local result = card.results[card.selected]
      local sides = diffs.sides(result.diff)
      if not sides then
        deps.notify(present.no_diff(result))
        return
      end
      float.close(true)
      local _, wide = deps.float.size()
      deps.diff.open(sides, present.diff_labels(card, result, sides.header), not wide, function()
        cards.open(run, entry, card.selected)
      end)
    end

    local detail = function()
      local lines, legend, title = present.detail(card, deps.float.size())
      float.show(lines, { q = list, d = diff }, 1, legend, title)
    end

    local move = function(step)
      return function()
        card.selected = math.max(1, math.min(#card.results, card.selected + step))
        list()
      end
    end

    list = function()
      local width, wide = deps.float.size()
      local lines, legend, title = present.lines(card, width, wide)
      float.show(lines, {
        j = move(1),
        k = move(-1),
        ["<Down>"] = move(1),
        ["<Up>"] = move(-1),
        ["<CR>"] = detail,
        d = diff,
        q = function()
          float.close()
        end,
      }, HEAD + card.selected, legend, title)
    end

    list()
  end

  return cards
end

return M
