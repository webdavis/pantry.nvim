return require("pantry.ansible.trust.part").new({
  fs = vim.fs,
  uv = vim.uv,
  confirm = function(question)
    local asked, answer = pcall(vim.fn.input, question .. " [y/N] ")
    return asked and answer:lower():match("^y") ~= nil
  end,
})
