local t = require("test.testutil")

local JAR = "lua/pantry/sticky-context/"

local sources_in = function(layer)
  local sources = {}
  for _, path in ipairs(vim.fn.globpath(JAR .. layer, "**/*.lua", false, true)) do
    sources[path] = table.concat(vim.fn.readfile(path), "\n")
  end
  return sources
end

local files_that_mention = function(layer, pattern)
  local files = {}
  for path, source in pairs(sources_in(layer)) do
    if source:find(pattern) then
      files[#files + 1] = path
    end
  end
  table.sort(files)
  return files
end

t.describe("sticky-context layers", function()
  t.it("the core never calls Neovim", function()
    t.eq({}, files_that_mention("core", "vim%."))
  end)

  t.it("the presentation never calls Neovim", function()
    t.eq({}, files_that_mention("present", "vim%."))
  end)

  t.it("the core never loads the presentation", function()
    t.eq({}, files_that_mention("core", "sticky%-context%.present"))
  end)
end)
