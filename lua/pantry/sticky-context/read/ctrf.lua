local report_time = require("pantry.sticky-context.read.report_time")

local M = {}

local function time(value)
  return type(value) == "number" and value > 0 and value or nil
end

M.new = function(deps)
  return function(text, modified)
    local ok, report = pcall(deps.decode, text)
    local results = ok and type(report) == "table" and report.results
    if type(results) ~= "table" or type(results.tests) ~= "table" then
      return {}
    end
    local summary = results.summary
    local stopped = type(summary) == "table" and time(summary.stop) or report_time.iso(report.timestamp) or modified
    local records = {}
    for _, test in ipairs(results.tests) do
      if type(test) == "table" and type(test.name) == "string" and type(test.status) == "string" then
        records[#records + 1] = {
          file = type(test.filePath) == "string" and test.filePath or nil,
          name = test.name,
          line = type(test.line) == "number" and test.line or nil,
          status = test.status,
          message = type(test.message) == "string" and test.message or nil,
          parameters = type(test.parameters) == "table" and test.parameters or nil,
          time = time(test.stop) or stopped,
        }
      end
    end
    return records
  end
end

return M
