local t = require("test.testutil")
local cli = require("pantry.packtools.adapters.cli")

t.describe("packtools cli bisect", function()
  t.it("runs each bisect step, prints its rows as one line of JSON and says whether it worked", function()
    local lines = {}
    local write = function(line)
      lines[#lines + 1] = line
    end
    local step = function(name)
      return function()
        return { { plugin = name, restart = true } }
      end
    end
    local bisecting = {
      bisect_start = step("start"),
      bisect_good = step("good"),
      bisect_bad = step("bad"),
      bisect_reset = step("reset"),
    }

    local results = vim.tbl_map(function(name)
      return cli.print(bisecting, name, write)
    end, { "bisect_start", "bisect_good", "bisect_bad", "bisect_reset" })

    t.eq({
      { true, true, true, true },
      {
        '[{"plugin":"start","restart":true}]',
        '[{"plugin":"good","restart":true}]',
        '[{"plugin":"bad","restart":true}]',
        '[{"plugin":"reset","restart":true}]',
      },
    }, { results, lines })
  end)
end)
