package.path = "deps/luacov/src/?.lua;" .. package.path
local runner = require("luacov.runner")
local stats = require("luacov.stats")
local reporter = require("luacov.reporter")

local root = vim.fn.getcwd() .. "/lua/pantry/"
local merged = {}
for name in vim.fs.dir("deps/runs/coverage/stats") do
  for file, lines in pairs(stats.load("deps/runs/coverage/stats/" .. name)) do
    if vim.startswith(file, root) then
      if merged[file] then
        runner.update_stats(merged[file], lines)
      else
        merged[file] = lines
      end
    end
  end
end
for name, kind in vim.fs.dir(root, { depth = math.huge }) do
  if kind == "file" and name:match("%.lua$") then
    merged[root .. name] = merged[root .. name] or { max = 0, max_hits = 0 }
  end
end

local statsfile = "deps/runs/coverage/stats.out"
stats.save(statsfile, merged)
runner.load_config({ statsfile = statsfile, reportfile = "deps/runs/coverage/report.txt" })

local jars = {}
local Report = setmetatable({}, reporter.DefaultReporter)
Report.__index = Report

function Report:on_end_file(file, hits, misses)
  reporter.DefaultReporter.on_end_file(self, file, hits, misses)
  local jar = file:sub(#root + 1):match("^(.-)/") or "pantry"
  jars[jar] = jars[jar] or { hits = 0, lines = 0 }
  jars[jar].hits = jars[jar].hits + hits
  jars[jar].lines = jars[jar].lines + hits + misses
end

reporter.report(Report)

local names = vim.tbl_keys(jars)
table.sort(names)
local total = { hits = 0, lines = 0 }
local line = function(name, counts)
  print(
    ("%-16s %6.1f%%  %5d of %5d lines"):format(
      name,
      100 * counts.hits / math.max(counts.lines, 1),
      counts.hits,
      counts.lines
    )
  )
end
for _, name in ipairs(names) do
  line(name, jars[name])
  total.hits = total.hits + jars[name].hits
  total.lines = total.lines + jars[name].lines
end
line("total", total)
