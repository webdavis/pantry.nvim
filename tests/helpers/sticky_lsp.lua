local leaks = require("tests.helpers.leaks")

local M = {}

M.client = function(answers)
  return leaks.track({
    name = "fake",
    offset_encoding = "utf-8",
    root_dir = "/project",
    supports_method = function(_, method)
      return answers[method] ~= nil
    end,
    request = function(_, method, params, callback)
      local answer = answers[method]
      callback(nil, type(answer) == "function" and answer(params) or answer)
      return true
    end,
  }, "sticky LSP client")
end

return M
