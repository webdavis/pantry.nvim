local t = require("test.testutil")
local nav = require("pantry.search.nav")
local eq = t.eq

t.describe("search nav", function()
  local at = function(row, col)
    return { row = row, col = col, end_col = col + 3 }
  end

  local found = { at(0, 0), at(2, 4), at(2, 10), at(5, 0) }

  local over = function(list)
    return function(from, backward, inclusive)
      local key = from.row * 1000 + from.col
      local first, last, step = 1, #list, 1
      if backward then
        first, last, step = #list, 1, -1
      end
      for index = first, last, step do
        local hit = list[index]
        local at = hit.row * 1000 + hit.col
        if at == key and inclusive or (backward and at < key) or (not backward and at > key) then
          return hit
        end
      end
    end
  end

  local edges = { first = { row = 0, col = 0 }, last = { row = 5, col = 99 } }
  local everything = function()
    return true
  end
  local seek = function(from, backward, wrapscan, allows)
    return { nav.seek(over(found), from, backward, wrapscan, allows or everything, edges) }
  end

  t.it("a step forward lands on the next match after the cursor", function()
    eq({ found[2] }, seek({ row = 0, col = 0 }, false, true))
    eq({ found[3] }, seek({ row = 2, col = 5 }, false, true))
  end)

  t.it("a step back lands on the match before the cursor", function()
    eq({ found[3] }, seek({ row = 5, col = 0 }, true, true))
    eq({ found[2] }, seek({ row = 2, col = 5 }, true, true))
  end)

  t.it("a step past either end wraps around when 'wrapscan' is on", function()
    eq({ found[1], "top" }, seek({ row = 5, col = 0 }, false, true))
    eq({ found[4], "bottom" }, seek({ row = 0, col = 0 }, true, true))
    eq({}, seek({ row = 5, col = 0 }, false, false))
    eq({}, seek({ row = 0, col = 0 }, true, false))
  end)

  t.it("a step passes over the matches the scope leaves out, and stops after one lap", function()
    local only_last = function(hit)
      return hit.row == 5
    end
    local none = function()
      return false
    end

    eq({ found[4] }, seek({ row = 0, col = 0 }, false, true, only_last))
    eq({ found[4], "top" }, seek({ row = 5, col = 0 }, false, true, only_last))
    eq({}, seek({ row = 2, col = 5 }, false, true, none))
  end)

  t.it("a count picks that match, held between the first and the last", function()
    eq(3, nav.pick(found, 3))
    eq(4, nav.pick(found, 99))
    eq(1, nav.pick(found, 0))
    eq(nil, nav.pick({}, 1))
  end)
end)
