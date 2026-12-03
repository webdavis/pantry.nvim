local or_miss = require("pantry.clipboard.or_miss")

return {
  command = {
    desc = "Copy the last command",
    text = function()
      return or_miss(vim.fn.histget(":", -1), "no command yet")
    end,
  },
  search = {
    desc = "Copy the last search pattern",
    text = function()
      return or_miss(vim.fn.getreg("/"), "no search yet")
    end,
  },
  message = {
    desc = "Copy the last message",
    text = function()
      local messages = vim.split(vim.fn.execute("messages"), "\n", { trimempty = true })
      return or_miss(messages[#messages], "no message yet")
    end,
  },
  cwd = {
    desc = "Copy the working directory",
    text = function()
      return vim.fn.getcwd()
    end,
  },
}
