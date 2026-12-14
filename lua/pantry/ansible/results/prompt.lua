local M = {}

-- Typed answers can hold extra-var values, so they leave no trace in the input history that shada saves.
M.ask = function(prompt, default)
  local asked, answer = pcall(vim.fn.input, { prompt = prompt, default = default or "", cancelreturn = vim.NIL })
  if not asked or answer == vim.NIL then
    return nil
  end
  vim.fn.histdel("input", -1)
  return answer
end

M.secret = function(prompt)
  local asked, answer = pcall(vim.fn.inputsecret, prompt)
  return asked and answer ~= "" and answer or nil
end

return M
